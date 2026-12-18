#if Syntax
    public import SwiftSyntax

    extension Algebra.Shape.Syntax {
        public enum Conformance {}
    }

    extension Algebra.Shape.Syntax.Conformance {
        public static func contains(_ name: String, in declaration: some DeclGroupSyntax) -> Bool {
            let inheritance: InheritanceClauseSyntax?
            if let value = declaration.as(StructDeclSyntax.self) {
                inheritance = value.inheritanceClause
            } else if let value = declaration.as(EnumDeclSyntax.self) {
                inheritance = value.inheritanceClause
            } else if let value = declaration.as(ProtocolDeclSyntax.self) {
                inheritance = value.inheritanceClause
            } else {
                return false
            }
            return inheritance?.inheritedTypes.contains {
                let spelling = $0.type.trimmedDescription
                return spelling == name || spelling == "Swift." + name || spelling == "Swift::" + name
            } ?? false
        }
    }
#endif
