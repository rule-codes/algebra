#if Syntax
    import SwiftSyntax
    import Algebra_Shape

    extension Algebra.Shape.Syntax.Recursion {
        struct Itself {
            let scope: Algebra.Shape.Syntax.Member.Scope
            private let name: String
            private let applied: String

            init(_ declaration: EnumDeclSyntax) {
                scope = Algebra.Shape.Syntax.Member.Scope(declaration)
                name = declaration.name.text
                let parameters = declaration.genericParameterClause?.parameters.map(\.name.text) ?? []
                applied = name + (parameters.isEmpty ? "" : "<" + parameters.joined(separator: ",") + ">")
            }
        }
    }

    extension Algebra.Shape.Syntax.Recursion.Itself {
        func matches(_ type: TypeSyntax) -> Bool {
            let text = Algebra.Shape.Syntax.Recursion.unparenthesized(scope.expanded(type)).trimmedDescription
            return text == "Self" || text == name || text.filter { !$0.isWhitespace } == applied
        }
    }
#endif
