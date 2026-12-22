#if Syntax
    public import SwiftSyntax

    extension Algebra.Shape.Syntax {
        public enum Conformance {}
    }

    extension Algebra.Shape.Syntax.Conformance {
        public static func contains(_ name: String, in declaration: some DeclGroupSyntax) -> Bool {
            declaration.inheritanceClause?.inheritedTypes.contains { names($0.type, name) } ?? false
        }

        private static func names(_ type: TypeSyntax, _ name: String) -> Bool {
            if let attributed = type.as(AttributedTypeSyntax.self) { return names(attributed.baseType, name) }
            if let composition = type.as(CompositionTypeSyntax.self) {
                return composition.elements.contains { names($0.type, name) }
            }
            let spelling = type.trimmedDescription
            return spelling == name || spelling == "Swift." + name || spelling == "Swift::" + name
        }
    }
#endif
