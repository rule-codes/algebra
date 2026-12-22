#if Syntax
    public import SwiftSyntax
    import SwiftSyntaxBuilder

    extension Algebra.Shape.Syntax.Mapping {
        public struct Parameter {
            public let target: String
            public let forward: String?
            public let backward: String?
            public init(_ target: String, forward: String? = nil, backward: String? = nil) {
                self.target = target
                self.forward = forward
                self.backward = backward
            }
        }

        public static func members(
            of declaration: some DeclGroupSyntax,
            method: String,
            parameters requested: [Parameter]
        ) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
            let mappings = requested.map {
                Parameter(
                    Algebra.Shape.Syntax.Member.unused($0.target, in: declaration),
                    forward: $0.forward,
                    backward: $0.backward
                )
            }
            let parameters: [String]
            let name: String
            let fields: [Algebra.Shape.Syntax.Expression]
            let structure: Algebra.Shape.Syntax.Product?
            let cases: [EnumCaseElementSyntax]
            if let value = declaration.as(StructDeclSyntax.self) {
                let shape = try Algebra.Shape.Syntax.Product(value, arity: Cardinal(UInt(mappings.count)))
                structure = shape
                parameters = shape.parameters
                name = value.name.text
                fields = shape.fields
                cases = []
            } else if let value = declaration.as(EnumDeclSyntax.self) {
                guard let generics = value.genericParameterClause,
                    generics.parameters.count == mappings.count,
                    generics.parameters.allSatisfy({ $0.inheritedType == nil }),
                    value.genericWhereClause == nil
                else {
                    throw Algebra.Shape.Failure("requires \(mappings.count) unconstrained generic parameter(s)")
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
                body = "\(target)(\(values.joined(separator: ", ")))"
            } else {
                guard let enumeration = declaration.as(EnumDeclSyntax.self) else {
                    throw Algebra.Shape.Failure("mapping requires a struct or enum")
                }
                let names = mappings.flatMap { [$0.forward, $0.backward].compactMap { $0 } }.joined(separator: ", ")
                let branches = try cases.map { item throws(Algebra.Shape.Failure) in
                    let element = Algebra.Shape.Syntax.Member.unescaped(item.name.text)
                    let payloads = Algebra.Shape.Syntax.Recursion.parameters(of: item)
                    if payloads.isEmpty { return "case .\(element): return .\(element)" }
                    let labels = payloads.map {
                        Algebra.Shape.Syntax.Recursion.label(of: $0).map { Algebra.Shape.Syntax.Member.unescaped($0) + ": " } ?? ""
                    }
                    let bound = payloads.indices.map { "value\($0)" }.joined(separator: ", ")
                    let values = try payloads.enumerated().map { index, payload throws(Algebra.Shape.Failure) in
                        labels[index]
                            + (Algebra.Shape.Syntax.Recursion.isRecursive(payload.type, in: enumeration)
                                ? "value\(index).\(method)(\(names))"
                                : try apply(
                                    Algebra.Shape.Syntax.Expression(
                                        try Algebra.Shape.Syntax.Member.resolving(payload.type, in: enumeration),
                                        parameters: Set(parameters)
                                    ),
                                    to: "value\(index)",
                                    forward: forward,
                                    backward: backward
                                ))
                    }
                    return "case let .\(element)(\(bound)): return .\(element)(\(values.joined(separator: ", ")))"
                }
                body = "switch self { \(branches.joined(separator: "\n")) }"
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
