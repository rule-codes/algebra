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
            var functions = Functions(forward, backward)
            return try emit(type, value: value, functions: &functions, direction: .forward, depth: 0)
        }

        private static func emit(
            _ shape: Algebra.Shape.Syntax.Expression,
            value: String,
            functions: inout Functions,
            direction: Algebra.Shape.Mapping.Direction,
            depth: Int
        ) throws(Algebra.Shape.Failure) -> String {
            switch shape {
            case .constant, .parameter, .unsupported:
                let plan = try Algebra.Shape.Mapping.derive(
                    shape.algebra,
                    forward: functions.forwardVariables,
                    backward: functions.backwardVariables,
                    direction: direction
                )
                guard case .transform(let variable, _) = plan,
                    let transform = (direction == .forward ? functions.forward : functions.backward)[variable.name]
                else { return value }
                return "\(transform)(\(value))"

            case .array(let element), .optional(let element):
                let variable = bound("element\(depth)", avoiding: functions.names())
                let mapped = try emit(
                    element,
                    value: variable,
                    functions: &functions,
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
                            functions: &functions,
                            direction: direction,
                            depth: depth &+ 1
                        ))
                }
                return "(\(fields.joined(separator: ", ")))"

            case .arrow(let inputs, let output):
                let names = functions.names()
                let arguments = inputs.indices.map { bound("argument\(depth)_\($0)", avoiding: names) }
                let mapped = try zip(inputs, arguments).map { input, argument throws(Algebra.Shape.Failure) in
                    try emit(
                        input,
                        value: argument,
                        functions: &functions,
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
                let kept = bound("output\(depth)", avoiding: functions.names())
                let result = try emit(
                    output,
                    value: binds ? kept : call,
                    functions: &functions,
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

        private static func distinct(
            _ requested: [Parameter],
            in declaration: some DeclGroupSyntax
        ) -> [Parameter] {
            var taken = Set(declaration.tokens(viewMode: .sourceAccurate).map(\.text))
            var reached: [String: String] = [:]
            return requested.map { request in
                var target = reached[request.target] ?? request.target
                while !taken.insert(target).inserted { target += "_" }
                reached[request.target] = target
                return Parameter(target, forward: request.forward, backward: request.backward)
            }
        }

        public static func members(
            of declaration: some DeclGroupSyntax,
            method: String,
            parameters requested: [Parameter]
        ) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
            let parameters: [String]
            let name: String
            let fields: [Algebra.Shape.Syntax.Expression]
            let source: Source
            if let value = declaration.as(StructDeclSyntax.self) {
                let shape = try Algebra.Shape.Syntax.Product(value, arity: Cardinal(UInt(requested.count)))
                if !requested.isEmpty {
                    let scope = Algebra.Shape.Syntax.Member.Scope(value)
                    for property in shape.properties.fields
                    where Self.stores(value.name.text, in: scope.expanded(property.type)) {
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
                    generics.parameters.count == requested.count,
                    generics.parameters.allSatisfy({ $0.specifier == nil && $0.inheritedType == nil }),
                    value.genericWhereClause == nil
                else {
                    throw Algebra.Shape.Failure("requires \(requested.count) unconstrained generic parameter(s)")
                }
                try Algebra.Shape.Syntax.Recursion.validate(value)
                parameters = generics.parameters.map(\.name.text)
                name = value.name.text
                let cases = Algebra.Shape.Syntax.Recursion.elements(of: value)
                source = .sum(value, cases)
                let known = Set(parameters)
                let scope = Algebra.Shape.Syntax.Member.Scope(value)
                fields = try cases.flatMap { Algebra.Shape.Syntax.Recursion.parameters(of: $0) }.map {
                    payload throws(Algebra.Shape.Failure) in
                    Algebra.Shape.Syntax.Expression(
                        try scope.resolving(payload.type),
                        parameters: known
                    )
                }
            } else {
                throw Algebra.Shape.Failure("mapping requires a struct or enum")
            }
            var distinct: Set<String> = []
            for parameter in parameters where !distinct.insert(parameter).inserted {
                throw Algebra.Shape.Failure("does not support two generic parameters of one name")
            }
            let mappings = Self.distinct(requested, in: declaration)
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
            var functions = Functions(forward, backward)
            switch source {
            case .product(let structure):
                let values = try zip(structure.properties.fields, fields).map { field, shape throws(Algebra.Shape.Failure) in
                    Algebra.Shape.Syntax.Member.unescaped(field.name) + ": "
                        + (try emit(
                            shape,
                            value: "self.\(Algebra.Shape.Syntax.Member.unescaped(field.name))",
                            functions: &functions,
                            direction: .forward,
                            depth: 0
                        ))
                }
                body = ".init(\(values.joined(separator: ", ")))"

            case .sum(let enumeration, let cases):
                let names = mappings.flatMap { [$0.forward, $0.backward].compactMap { $0 } }.joined(separator: ", ")
                let known = Set(parameters)
                let itself = Algebra.Shape.Syntax.Recursion.Itself(enumeration)
                let branches = try cases.filter { !Algebra.Shape.Syntax.Recursion.isUnavailable($0) }.map { item throws(Algebra.Shape.Failure) in
                    let element = Algebra.Shape.Syntax.Member.unescaped(item.name.text)
                    let payloads = Algebra.Shape.Syntax.Recursion.parameters(of: item)
                    if payloads.isEmpty {
                        return "case .\(element): \(Algebra.Shape.Syntax.Recursion.guarded("return .\(element)", by: item))"
                    }
                    let values = payloads.indices.map { Self.bound("value\($0)", avoiding: functions.names()) }
                    let bound = values.joined(separator: ", ")
                    let mapped = try zip(payloads, values).map { payload, value throws(Algebra.Shape.Failure) in
                        let label =
                            Algebra.Shape.Syntax.Recursion.label(of: payload).map { Algebra.Shape.Syntax.Recursion.argument($0) + ": " } ?? ""
                        return label
                            + (itself.matches(payload.type)
                                ? "\(value).\(method)(\(names))"
                                : try emit(
                                    Algebra.Shape.Syntax.Expression(
                                        try itself.scope.resolving(payload.type),
                                        parameters: known
                                    ),
                                    value: value,
                                    functions: &functions,
                                    direction: .forward,
                                    depth: 0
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
