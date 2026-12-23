#if Syntax
    public import SwiftSyntax

    extension Algebra.Shape.Syntax {
        public enum Access {}
    }

    extension Algebra.Shape.Syntax.Access {
        public static func modifier(
            of declaration: some DeclGroupSyntax
        ) -> DeclModifierSyntax? {
            for modifier in declaration.modifiers {
                switch modifier.name.tokenKind {
                case .keyword(.public), .keyword(.package), .keyword(.fileprivate):
                    return modifier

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
