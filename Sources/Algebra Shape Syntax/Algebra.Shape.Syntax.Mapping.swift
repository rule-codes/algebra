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
            let plan = try Algebra.Shape.Mapping.derive(
                type.algebra,
                forward: Set(forward.keys.map(Algebra.Shape.Variable.init)),
                backward: Set(backward.keys.map(Algebra.Shape.Variable.init))
            )
            return try emit(
                plan,
                shape: type,
                value: value,
                forward: forward,
                backward: backward,
                depth: 0
            )
        }

        private static func emit(
            _ plan: Algebra.Shape.Mapping,
            shape: Algebra.Shape.Syntax.Expression,
            value: String,
            forward: [String: String],
            backward: [String: String],
            depth: Int
        ) throws(Algebra.Shape.Failure) -> String {
            switch (plan, shape) {
            case (.identity, _): return value

            case (.transform(let variable, let direction), _):
                guard let transform = (direction == .forward ? forward : backward)[variable.name]
                else {
                    throw Algebra.Shape.Failure("missing Swift representation of a mapping")
                }
                return "\(transform)(\(value))"

            case (.list(let child), .array(let element)):
                let variable = bound("element\(depth)", avoiding: Set(forward.values).union(backward.values))
                return
                    "(\(value)).map { \(variable) in \(try emit(child, shape: element, value: variable, forward: forward, backward: backward, depth: depth + 1)) }"

            case (.sum(let children), .optional(let element)):
                guard children.count == 2 else {
                    throw Algebra.Shape.Failure("optional mapping must have two alternatives")
                }
                let variable = bound("element\(depth)", avoiding: Set(forward.values).union(backward.values))
                return
                    "(\(value)).map { \(variable) in \(try emit(children[1], shape: element, value: variable, forward: forward, backward: backward, depth: depth + 1)) }"

            case (.product(let children), .tuple(let coordinates)):
                guard children.count == coordinates.count else {
                    throw Algebra.Shape.Failure("tuple mapping arity mismatch")
                }
                let fields = try coordinates.enumerated().map { index, coordinate throws(Algebra.Shape.Failure) in
                    let label = coordinate.label.map { $0 == "_" ? "" : "\($0): " } ?? ""
                    return label
                        + (try emit(
                            children[index],
                            shape: coordinate.type,
                            value: "(\(value)).\(index)",
                            forward: forward,
                            backward: backward,
                            depth: depth + 1
                        ))
                }
                return "(\(fields.joined(separator: ", ")))"

            case (.exponential(let domain, let codomain), .arrow(let inputs, let output)):
                guard case .product(let children) = domain, children.count == inputs.count else {
                    throw Algebra.Shape.Failure("function mapping arity mismatch")
                }
                let functions = Set(forward.values).union(backward.values)
                let arguments = inputs.indices.map { bound("argument\(depth)_\($0)", avoiding: functions) }
                let mapped = try inputs.enumerated().map { index, input throws(Algebra.Shape.Failure) in
                    try emit(
                        children[index],
                        shape: input,
                        value: arguments[index],
                        forward: forward,
                        backward: backward,
                        depth: depth + 1
                    )
                }
                let call = "(\(value))(\(mapped.joined(separator: ", ")))"
                let returnsValueOnce =
                    switch output {
                    case .tuple, .arrow: true
                    default: false
                    }
                let binds = returnsValueOnce && codomain != .identity
                let kept = bound("output\(depth)", avoiding: functions)
                let result = try emit(
                    codomain,
                    shape: output,
                    value: binds ? kept : call,
                    forward: forward,
                    backward: backward,
                    depth: depth + 1
                )
                let head = arguments.isEmpty ? "" : arguments.joined(separator: ", ") + " in "
                return binds
                    ? "{ \(head)let \(kept) = \(call)\nreturn \(result) }"
                    : "{ \(head)\(result) }"

            default: throw Algebra.Shape.Failure("Swift representation does not match the derived mapping")
            }
        }

        private static func bound(_ name: String, avoiding taken: Set<String>) -> String {
            var candidate = name
            while taken.contains(candidate) { candidate += "_" }
            return candidate
        }

        private static func stores(_ name: String, in type: TypeSyntax) -> Bool {
            final class Stored: SyntaxVisitor {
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
            let visitor = Stored(name)
            visitor.walk(type)
            return visitor.found
        }

        private static func isUnavailable(_ element: EnumCaseElementSyntax) -> Bool {
            guard let declaration = element.parent?.parent?.as(EnumCaseDeclSyntax.self) else { return false }
            return declaration.attributes.contains { attribute in
                guard let arguments = attribute.as(AttributeSyntax.self)?.arguments?.as(AvailabilityArgumentListSyntax.self),
                    arguments.first?.argument.trimmedDescription == "*"
                else { return false }
                return arguments.contains { $0.argument.trimmedDescription == "unavailable" }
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
            let structure: Algebra.Shape.Syntax.Product?
            let cases: [EnumCaseElementSyntax]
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
                structure = shape
                parameters = shape.parameters
                name = value.name.text
                fields = shape.fields
                cases = []
            } else if let value = declaration.as(EnumDeclSyntax.self) {
                guard let generics = value.genericParameterClause,
                    generics.parameters.count == mappings.count,
                    generics.parameters.allSatisfy({ $0.specifier == nil && $0.inheritedType == nil }),
                    value.genericWhereClause == nil
                else {
                    throw Algebra.Shape.Failure("requires \(mappings.count) unconstrained generic parameter(s)")
                }
                guard value.inheritanceClause?.inheritedTypes.contains(where: { $0.type.is(SuppressedTypeSyntax.self) }) != true
                else {
                    throw Algebra.Shape.Failure("does not support a type that suppresses `Copyable` or `Escapable`")
                }
                try Algebra.Shape.Syntax.Recursion.validate(value)
                parameters = generics.parameters.map(\.name.text)
                name = value.name.text
                structure = nil
                cases = Algebra.Shape.Syntax.Recursion.elements(of: value)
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
            let escaping =
                mappings.contains { $0.backward != nil } || fields.contains { $0.hasArrow }
                ? "@escaping " : ""
            let forward = Dictionary(
                uniqueKeysWithValues: zip(parameters, mappings).compactMap { name, map in
                    map.forward.map { (name, $0) }
                }
            )
            let backward = Dictionary(
                uniqueKeysWithValues: zip(parameters, mappings).compactMap { name, map in
                    map.backward.map { (name, $0) }
                }
            )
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
            if let structure {
                let values = try structure.properties.fields.enumerated().map { index, field throws(Algebra.Shape.Failure) in
                    Algebra.Shape.Syntax.Member.unescaped(field.name) + ": "
                        + (try apply(
                            fields[index],
                            to: "self.\(Algebra.Shape.Syntax.Member.unescaped(field.name))",
                            forward: forward,
                            backward: backward
                        ))
                }
                body = ".init(\(values.joined(separator: ", ")))"
            } else if let enumeration = declaration.as(EnumDeclSyntax.self) {
                let names = mappings.flatMap { [$0.forward, $0.backward].compactMap { $0 } }.joined(separator: ", ")
                let branches = try cases.filter { !Self.isUnavailable($0) }.map { item throws(Algebra.Shape.Failure) in
                    let element = Algebra.Shape.Syntax.Member.unescaped(item.name.text)
                    let payloads = Algebra.Shape.Syntax.Recursion.parameters(of: item)
                    if payloads.isEmpty { return "case .\(element): return .\(element)" }
                    let labels = payloads.map {
                        Algebra.Shape.Syntax.Recursion.label(of: $0).map { Algebra.Shape.Syntax.Recursion.argument($0) + ": " } ?? ""
                    }
                    let values = payloads.indices.map { Self.bound("value\($0)", avoiding: functions) }
                    let bound = values.joined(separator: ", ")
                    let mapped = try payloads.enumerated().map { index, payload throws(Algebra.Shape.Failure) in
                        labels[index]
                            + (Algebra.Shape.Syntax.Recursion.isRecursive(payload.type, in: enumeration)
                                ? "\(values[index]).\(method)(\(names))"
                                : try apply(
                                    Algebra.Shape.Syntax.Expression(
                                        try Algebra.Shape.Syntax.Member.resolving(payload.type, in: enumeration),
                                        parameters: Set(parameters)
                                    ),
                                    to: values[index],
                                    forward: forward,
                                    backward: backward
                                ))
                    }
                    return "case let .\(element)(\(bound)): return .\(element)(\(mapped.joined(separator: ", ")))"
                }
                body = "switch self { \(branches.joined(separator: "\n")) }"
            } else {
                throw Algebra.Shape.Failure("mapping requires a struct or enum")
            }
            return [
                DeclSyntax(
                    stringLiteral: """
                        \(Algebra.Shape.Syntax.Recursion.access(of: declaration))func \(method)<\(generics)>(\(arguments)) -> \(target) {
                            \(body)
                        }
                        """
                )
            ]
        }
    }
#endif
