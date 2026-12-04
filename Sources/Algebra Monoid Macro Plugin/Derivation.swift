#if Syntax
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Algebra_Shape_Macro_Support

    enum Derivation {}

    extension Derivation {
        static func members(of declaration: some DeclGroupSyntax) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
            guard let structure = declaration.as(StructDeclSyntax.self) else {
                throw Algebra.Shape.Failure(
                    "@Monoid derives product monoids on structs; sums need an explicit operation"
                )
            }
            let properties = Algebra.Shape.Syntax.Properties(structure, initializer: .memberwise)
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
            let parameters = fields.map {
                "\($0.name): Algebra::Algebra.Monoid<\($0.type.trimmedDescription)>"
            }.joined(separator: ", ")
            let identity = fields.map { "\($0.name): \($0.name).identity" }.joined(separator: ", ")
            let combine = fields.map {
                "\($0.name): \($0.name).combining(lhs.\($0.name), rhs.\($0.name))"
            }.joined(separator: ", ")
            return [
                DeclSyntax(
                    stringLiteral: """
                        \(Algebra.Shape.Syntax.Recursion.access(of: structure))static func monoid(\(parameters)) -> Algebra::Algebra.Monoid<Self> {
                            .init(identity: Self(\(identity)), combining: { lhs, rhs in Self(\(combine)) })
                        }
                        """
                )
            ]
        }
    }
#endif
