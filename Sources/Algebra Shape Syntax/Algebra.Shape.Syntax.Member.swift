#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public enum Member {}
    }

    extension Algebra.Shape.Syntax.Member {
        public static func unescaped(_ name: String) -> String {
            guard name.hasPrefix("`"), name.hasSuffix("`") else { return name }
            let bare = String(name.dropFirst().dropLast())
            let isWord =
                bare.first?.isNumber == false && bare.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
            return isWord && !["self", "Self", "Type", "Protocol", "init", "inout"].contains(bare) ? bare : name
        }

        public static func unused(
            _ name: String,
            in declaration: some DeclGroupSyntax,
            avoiding reserved: Set<String> = []
        ) -> String {
            var candidate = name
            while reserved.contains(candidate)
                || declaration.tokens(viewMode: .sourceAccurate).contains(where: { $0.text == candidate })
            { candidate += "_" }
            return candidate
        }

        public static func resolving(
            _ type: TypeSyntax,
            in declaration: some DeclGroupSyntax
        ) throws(Algebra.Shape.Failure) -> TypeSyntax {
            try Scope(declaration).resolving(type)
        }

        static func references(in type: TypeSyntax, to names: Set<String>, through owner: String?) -> Set<String> {
            let visitor = References(names, owner: owner)
            visitor.walk(type)
            return visitor.found
        }

        private final class References: SyntaxVisitor {
            let names: Set<String>
            let owner: String?
            var found: Set<String> = []
            init(_ names: Set<String>, owner: String?) {
                self.names = names
                self.owner = owner
                super.init(viewMode: .sourceAccurate)
            }
            override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
                if node.moduleSelector == nil && names.contains(node.name.text) { found.insert(node.name.text) }
                return .visitChildren
            }
            override func visit(_ node: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
                if let base = node.baseType.as(IdentifierTypeSyntax.self), base.moduleSelector == nil,
                    base.name.text == "Self" || base.name.text == owner, names.contains(node.name.text)
                {
                    found.insert(node.name.text)
                }
                return .visitChildren
            }
        }
    }
#endif
