#if Syntax
    public import SwiftSyntax

    extension Algebra.Shape.Syntax {
        public enum Access {}
    }

    extension Algebra.Shape.Syntax.Access {
        public static func modifier(
            of declaration: some DeclGroupSyntax,
            lexicalContext: [Syntax] = []
        ) -> DeclModifierSyntax? {
            if let written = written(in: declaration.modifiers) { return written }
            guard !declaration.modifiers.contains(where: { $0.name.tokenKind == .keyword(.internal) }),
                let enclosing = lexicalContext.first?.as(ExtensionDeclSyntax.self)
            else { return nil }
            return written(in: enclosing.modifiers)
        }

        private static func written(in modifiers: DeclModifierListSyntax) -> DeclModifierSyntax? {
            for modifier in modifiers {
                switch modifier.name.tokenKind {
                case .keyword(.public), .keyword(.package), .keyword(.fileprivate):
                    return modifier.trimmed

                case .keyword(.private):
                    return DeclModifierSyntax(name: .keyword(.fileprivate))

                default:
                    continue
                }
            }
            return nil
        }
    }
#endif
