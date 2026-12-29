#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public struct Product {
            public let declaration: StructDeclSyntax
            public let properties: Algebra.Shape.Syntax.Properties
            public let parameters: [String]
            public let fields: [Algebra.Shape.Syntax.Expression]
            public let access: String

            public init(
                _ declaration: StructDeclSyntax,
                arity: Cardinal,
                memberwise initializer: Algebra.Shape.Syntax.Initializer = .required
            ) throws(Algebra.Shape.Failure) {
                self.declaration = declaration
                properties = Algebra.Shape.Syntax.Properties(declaration, memberwise: initializer)
                if !properties.diagnostics.isEmpty {
                    throw Algebra.Shape.Failure(properties.diagnostics.joined(separator: "; "))
                }
                let suppressed = declaration.inheritanceClause?.inheritedTypes.contains {
                    $0.type.is(SuppressedTypeSyntax.self)
                }
                guard suppressed != true else {
                    throw Algebra.Shape.Failure("does not support a type that suppresses `Copyable` or `Escapable`")
                }
                for field in properties.fields where !field.declaration.attributes.isEmpty {
                    let plain = ["usableFromInline", "available", "preconcurrency", "safe", "unsafe", "_spi", "exclusivity"]
                    let isPlain = field.declaration.attributes.allSatisfy { element in
                        element.as(AttributeSyntax.self).map { plain.contains($0.attributeName.trimmedDescription) } ?? false
                    }
                    guard isPlain else {
                        throw Algebra.Shape.Failure(
                            "does not support a property wrapper or other attribute on stored property `\(field.name)`"
                        )
                    }
                }
                guard let clause = declaration.genericParameterClause, Int(exactly: arity) == clause.parameters.count,
                    clause.parameters.allSatisfy({ $0.specifier == nil && $0.inheritedType == nil }),
                    declaration.genericWhereClause == nil
                else {
                    throw Algebra.Shape.Failure("requires \(Int(clamping: arity)) unconstrained type parameter(s)")
                }
                let names = clause.parameters.map(\.name.text)
                parameters = names
                let known = Set(names)
                let scope = Algebra.Shape.Syntax.Member.Scope(declaration)
                fields = try properties.fields.map { field throws(Algebra.Shape.Failure) in
                    Algebra.Shape.Syntax.Expression(
                        try scope.resolving(field.type),
                        parameters: known
                    )
                }
                if let reason = fields.compactMap(\.diagnostic).first { throw Algebra.Shape.Failure(reason) }
                access = Algebra.Shape.Syntax.Recursion.access(of: declaration)
            }
        }

    }

    extension Algebra.Shape.Syntax.Product: Swift.Sendable {}

    extension Algebra.Shape.Syntax.Product: Swift.Equatable {}
    extension Algebra.Shape.Syntax.Product: Swift.Hashable {}
#endif
