#if Syntax
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Algebra_Shape_Syntax

    enum Derivation {}

    extension Derivation {
        static func members(of declaration: some DeclGroupSyntax) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
            guard let structure = declaration.as(StructDeclSyntax.self) else {
                throw Algebra.Shape.Failure(
                    "@Monoid derives product monoids on structs; sums need an explicit operation"
                )
            }
            let properties = Algebra.Shape.Syntax.Properties(structure, memberwise: .required)
            guard properties.diagnostics.isEmpty else {
                throw Algebra.Shape.Failure(properties.diagnostics.joined(separator: "; "))
            }
            guard
                structure.inheritanceClause?.inheritedTypes.contains(where: {
                    $0.type.trimmedDescription == "~Copyable"
                }) != true
            else {
                throw Algebra.Shape.Failure(
                    "@Monoid uses Copyable Algebra.Monoid witnesses; owned products require an explicit ownership-aware algebra"
                )
            }
            let fields = properties.fields
            let left = Algebra.Shape.Syntax.Member.unused("lhs", in: declaration)
            let right = Algebra.Shape.Syntax.Member.unused("rhs", in: declaration)
            let parameters = fields.map {
                let type =
                    $0.type.as(ImplicitlyUnwrappedOptionalTypeSyntax.self).map {
                        "\($0.wrappedType.trimmedDescription)?"
                    } ?? $0.type.trimmedDescription
                return "\($0.name): Algebra::Algebra.Monoid<\(type)>"
            }.joined(separator: ", ")
            let identity = fields.map {
                "\(Algebra.Shape.Syntax.Member.unescaped($0.name)): \($0.name).identity"
            }.joined(separator: ", ")
            let combine = fields.map {
                let label = Algebra.Shape.Syntax.Member.unescaped($0.name)
                return "\(label): \($0.name)(\(left).\($0.name), \(right).\($0.name))"
            }.joined(separator: ", ")
            let captures = fields.map { "\($0.name) = \($0.name).combining" }.joined(separator: ", ")
            return [
                Algebra.Shape.Syntax.parsed(
                    """
                    \(Algebra.Shape.Syntax.Recursion.access(of: structure))static func monoid(\(parameters)) -> Algebra::Algebra.Monoid<Self> {
                        .init(identity: Self(\(identity)), combining: { [\(captures)] \(left), \(right) in Self(\(combine)) })
                    }
                    """
                )
            ]
        }
    }
#endif
