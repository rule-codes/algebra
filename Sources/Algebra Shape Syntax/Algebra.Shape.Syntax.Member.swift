#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public enum Member {}
    }

    extension Algebra.Shape.Syntax.Member {
        public static func unescaped(_ name: String) -> String {
            guard name.count > 2, name.hasPrefix("`"), name.hasSuffix("`") else { return name }
            let bare = String(name.dropFirst().dropLast())
            let isWord = bare.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
            return isWord && !["self", "Self", "Type", "Protocol", "init"].contains(bare) ? bare : name
        }

        public static func unused(_ name: String, in declaration: some DeclGroupSyntax) -> String {
            let taken = Set(declaration.tokens(viewMode: .sourceAccurate).map(\.text))
            var candidate = name
            while taken.contains(candidate) { candidate += "_" }
            return candidate
        }

        public static func resolving(
            _ type: TypeSyntax,
            in declaration: some DeclGroupSyntax
        ) throws(Algebra.Shape.Failure) -> TypeSyntax {
            var aliases: [String: TypeSyntax] = [:]
            var nested: Set<String> = []
            for member in declaration.memberBlock.members {
                if let alias = member.decl.as(TypeAliasDeclSyntax.self) {
                    if alias.genericParameterClause == nil {
                        aliases[alias.name.text] = alias.initializer.value.trimmed
                    } else {
                        nested.insert(alias.name.text)
                    }
                } else if let value = member.decl.as(StructDeclSyntax.self) {
                    nested.insert(value.name.text)
                } else if let value = member.decl.as(EnumDeclSyntax.self) {
                    nested.insert(value.name.text)
                } else if let value = member.decl.as(ClassDeclSyntax.self) {
                    nested.insert(value.name.text)
                }
            }
            guard !aliases.isEmpty || !nested.isEmpty else { return type }
            var result = type
            for _ in 0...aliases.count {
                result = Expansion(aliases).rewrite(result).cast(TypeSyntax.self)
            }
            let refused = Algebra.Shape.Syntax.Expression.references(in: result, parameters: nested)
            guard refused.isEmpty else {
                throw Algebra.Shape.Failure(
                    "does not support the nested type `\(refused.sorted().joined(separator: "`, `"))` in a stored type; supply an explicit implementation"
                )
            }
            return result
        }

        private final class Expansion: SyntaxRewriter {
            let aliases: [String: TypeSyntax]

            init(_ aliases: [String: TypeSyntax]) {
                self.aliases = aliases
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: IdentifierTypeSyntax) -> TypeSyntax {
                if node.moduleSelector == nil, node.genericArgumentClause == nil, let value = aliases[node.name.text] {
                    return value.with(\.leadingTrivia, node.leadingTrivia).with(\.trailingTrivia, node.trailingTrivia)
                }
                return super.visit(node)
            }
        }
    }
#endif
