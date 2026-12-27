#if Syntax
    public import SwiftSyntax
    import SwiftSyntaxBuilder
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public enum Mapping {}
    }

    extension Algebra.Shape.Syntax.Mapping {
        public static func apply(
            _ type: Algebra.Shape.Syntax.Expression,
            to value: String,
            forward: [String: String],
            backward: [String: String] = [:]
        ) throws(Algebra.Shape.Failure) -> String {
            try emit(type, value: value, forward: forward, backward: backward, direction: .forward, depth: 0)
        }

        private static func emit(
            _ shape: Algebra.Shape.Syntax.Expression,
            value: String,
            forward: [String: String],
            backward: [String: String],
            direction: Algebra.Shape.Mapping.Direction,
            depth: Int
        ) throws(Algebra.Shape.Failure) -> String {
            switch shape {
            case .constant, .parameter, .unsupported:
                let plan = try Algebra.Shape.Mapping.derive(
                    shape.algebra,
                    forward: Set(forward.keys.map(Algebra.Shape.Variable.init)),
                    backward: Set(backward.keys.map(Algebra.Shape.Variable.init)),
                    direction: direction
                )
                guard case .transform(let variable, _) = plan,
                    let transform = (direction == .forward ? forward : backward)[variable.name]
                else { return value }
                return "\(transform)(\(value))"

            case .array(let element), .optional(let element):
                let variable = bound("element\(depth)", avoiding: Set(forward.values).union(backward.values))
                let mapped = try emit(
                    element,
                    value: variable,
                    forward: forward,
                    backward: backward,
                    direction: direction,
                    depth: depth &+ 1
                )
                return "(\(value)).map { \(variable) in \(mapped) }"

            case .tuple(let coordinates):
                let fields = try coordinates.enumerated().map { index, coordinate throws(Algebra.Shape.Failure) in
                    (coordinate.label.map { $0 == "_" ? "" : "\($0): " } ?? "")
                        + (try emit(
                            coordinate.type,
                            value: "(\(value)).\(index)",
                            forward: forward,
                            backward: backward,
                            direction: direction,
                            depth: depth &+ 1
                        ))
                }
                return "(\(fields.joined(separator: ", ")))"

            case .arrow(let inputs, let output):
                let functions = Set(forward.values).union(backward.values)
                let arguments = inputs.indices.map { bound("argument\(depth)_\($0)", avoiding: functions) }
                let mapped = try zip(inputs, arguments).map { input, argument throws(Algebra.Shape.Failure) in
                    try emit(
                        input,
                        value: argument,
                        forward: forward,
                        backward: backward,
                        direction: direction == .forward ? .backward : .forward,
                        depth: depth &+ 1
                    )
                }
                let call = "(\(value))(\(mapped.joined(separator: ", ")))"
                let binds =
                    switch output {
                    case .tuple, .arrow: true
                    default: false
                    }
                let kept = bound("output\(depth)", avoiding: functions)
                let result = try emit(
                    output,
                    value: binds ? kept : call,
                    forward: forward,
                    backward: backward,
                    direction: direction,
                    depth: depth &+ 1
                )
                let head = arguments.isEmpty ? "" : arguments.joined(separator: ", ") + " in "
                return binds
                    ? "{ \(head)let \(kept) = \(call)\nreturn \(result) }"
                    : "{ \(head)\(result) }"
            }
        }

        private static func bound(_ name: String, avoiding taken: Set<String>) -> String {
            var candidate = name
            while taken.contains(candidate) { candidate += "_" }
            return candidate
        }

        private static func stores(_ name: String, in type: TypeSyntax) -> Bool {
            let visitor = Stored(name)
            visitor.walk(type)
            return visitor.found
        }

        private enum Source {
            case product(Algebra.Shape.Syntax.Product)
            case sum(EnumDeclSyntax, [EnumCaseElementSyntax])
        }

        private final class Stored: SyntaxVisitor {
            let name: String
            var found = false
            init(_ name: String) {
                self.name = name
                super.init(viewMode: .sourceAccurate)
            }
            override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
                if node.moduleSelector == nil, node.genericArgumentClause == nil,
                    node.name.text == name || node.name.text == "Self"
                {
                    found = true
                }
                return .visitChildren
            }
        }

        public static func members(
            of declaration: some DeclGroupSyntax,
            method: String,
            parameters requested: [Parameter]
        ) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
            var chosen: Set<String> = []
            let mappings = requested.map { request in
                let target = Algebra.Shape.Syntax.Member.unused(request.target, in: declaration, avoiding: chosen)
                chosen.insert(target)
                return Parameter(target, forward: request.forward, backward: request.backward)
            }
            let parameters: [String]
            let name: String
            let fields: [Algebra.Shape.Syntax.Expression]
            let source: Source
            if let value = declaration.as(StructDeclSyntax.self) {
                let shape = try Algebra.Shape.Syntax.Product(value, arity: Cardinal(UInt(mappings.count)))
                if !mappings.isEmpty {
                    for property in shape.properties.fields
                    where Self.stores(value.name.text, in: Algebra.Shape.Syntax.Member.expanded(property.type, in: value)) {
                        throw Algebra.Shape.Failure(
                            "does not support stored property `\(property.name)` holding the struct itself; supply an explicit implementation"
                        )
                    }
                }
                source = .product(shape)
                parameters = shape.parameters
                name = value.name.text
                fields = shape.fields
            } else if let value = declaration.as(EnumDeclSyntax.self) {
                guard let generics = value.genericParameterClause,
                    generics.parameters.count == mappings.count,
                    generics.parameters.allSatisfy({ $0.specifier == nil && $0.inheritedType == nil }),
                    value.genericWhereClause == nil
                else {
                    throw Algebra.Shape.Failure("requires \(mappings.count) unconstrained generic parameter(s)")
                }
                try Algebra.Shape.Syntax.Recursion.validate(value)
                parameters = generics.parameters.map(\.name.text)
                name = value.name.text
                let cases = Algebra.Shape.Syntax.Recursion.elements(of: value)
                source = .sum(value, cases)
                fields = try cases.flatMap { Algebra.Shape.Syntax.Recursion.parameters(of: $0) }.map {
                    payload throws(Algebra.Shape.Failure) in
                    Algebra.Shape.Syntax.Expression(
                        try Algebra.Shape.Syntax.Member.resolving(payload.type, in: value),
                        parameters: Set(parameters)
                    )
                }
            } else {
                throw Algebra.Shape.Failure("mapping requires a struct or enum")
            }
            for index in parameters.indices where parameters[..<index].contains(parameters[index]) {
                throw Algebra.Shape.Failure("does not support two generic parameters of one name")
            }
            let escaping =
                mappings.contains { $0.backward != nil } || fields.contains { $0.hasArrow }
                ? "@escaping " : ""
            let forward: [String: String] = zip(parameters, mappings).reduce(into: [:]) { $0[$1.0] = $1.1.forward }
            let backward: [String: String] = zip(parameters, mappings).reduce(into: [:]) { $0[$1.0] = $1.1.backward }
            let arguments = zip(parameters, mappings).flatMap { name, map in
                [
                    map.forward.map { "_ \($0): \(escaping)(\(name)) -> \(map.target)" },
                    map.backward.map { "_ \($0): \(escaping)(\(map.target)) -> \(name)" },
                ].compactMap { $0 }
            }.joined(separator: ", ")
            let generics = mappings.map(\.target).joined(separator: ", ")
            let target = "\(name)<\(generics)>"
            let body: String
            let functions = Set(forward.values).union(backward.values)
            switch source {
            case .product(let structure):
                let values = try zip(structure.properties.fields, fields).map { field, shape throws(Algebra.Shape.Failure) in
                    Algebra.Shape.Syntax.Member.unescaped(field.name) + ": "
                        + (try apply(
                            shape,
                            to: "self.\(Algebra.Shape.Syntax.Member.unescaped(field.name))",
                            forward: forward,
                            backward: backward
                        ))
                }
                body = ".init(\(values.joined(separator: ", ")))"

            case .sum(let enumeration, let cases):
                let names = mappings.flatMap { [$0.forward, $0.backward].compactMap { $0 } }.joined(separator: ", ")
                let branches = try cases.filter { !Algebra.Shape.Syntax.Recursion.isUnavailable($0) }.map { item throws(Algebra.Shape.Failure) in
                    let element = Algebra.Shape.Syntax.Member.unescaped(item.name.text)
                    let payloads = Algebra.Shape.Syntax.Recursion.parameters(of: item)
                    if payloads.isEmpty {
                        return "case .\(element): \(Algebra.Shape.Syntax.Recursion.guarded("return .\(element)", by: item))"
                    }
                    let values = payloads.indices.map { Self.bound("value\($0)", avoiding: functions) }
                    let bound = values.joined(separator: ", ")
                    let mapped = try zip(payloads, values).map { payload, value throws(Algebra.Shape.Failure) in
                        let label =
                            Algebra.Shape.Syntax.Recursion.label(of: payload).map { Algebra.Shape.Syntax.Recursion.argument($0) + ": " } ?? ""
                        return label
                            + (Algebra.Shape.Syntax.Recursion.isRecursive(payload.type, in: enumeration)
                                ? "\(value).\(method)(\(names))"
                                : try apply(
                                    Algebra.Shape.Syntax.Expression(
                                        try Algebra.Shape.Syntax.Member.resolving(payload.type, in: enumeration),
                                        parameters: Set(parameters)
                                    ),
                                    to: value,
                                    forward: forward,
                                    backward: backward
                                ))
                    }
                    return "case let .\(element)(\(bound)): return .\(element)(\(mapped.joined(separator: ", ")))"
                }
                body = "switch self { \(branches.joined(separator: "\n")) }"
            }
            return [
                Algebra.Shape.Syntax.parsed(
                    """
                    \(Algebra.Shape.Syntax.Recursion.access(of: declaration))func \(method)<\(generics)>(\(arguments)) -> \(target) {
                        \(body)
                    }
                    """
                )
            ]
        }
    }
#endif
