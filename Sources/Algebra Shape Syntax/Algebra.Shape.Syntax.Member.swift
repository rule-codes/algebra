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
            let result = expanded(type, in: declaration)
            let owner = declaration.asProtocol((any NamedDeclSyntax).self)?.name.text
            var nested: Set<String> = []
            var conditional: [TypeAliasDeclSyntax] = []
            collect(declaration.memberBlock.members, conditional: false, nested: &nested, aliases: &conditional)
            if !conditional.isEmpty {
                let parameters =
                    declaration.asProtocol((any WithGenericParametersSyntax).self)?.genericParameterClause?.parameters
                    .map(\.name.text) ?? []
                let dependent = Set(parameters + ["Self", owner].compactMap { $0 })
                    .union(nested)
                    .union(conditional.map(\.name.text))
                for alias in conditional
                where alias.genericParameterClause != nil
                    || !references(in: expanded(alias.initializer.value, in: declaration), to: dependent, through: owner)
                        .isEmpty
                {
                    nested.insert(alias.name.text)
                }
            }
            guard !nested.isEmpty else { return result }
            let refused = references(in: result, to: nested, through: owner)
            guard refused.isEmpty else {
                throw Algebra.Shape.Failure(
                    "does not support the nested type or conditional type alias `\(refused.sorted().joined(separator: "`, `"))` in a stored type; supply an explicit implementation"
                )
            }
            return result
        }

        private static func collect(
            _ members: MemberBlockItemListSyntax,
            conditional: Bool,
            nested: inout Set<String>,
            aliases: inout [TypeAliasDeclSyntax]
        ) {
            for member in members {
                if let alias = member.decl.as(TypeAliasDeclSyntax.self) {
                    if conditional {
                        aliases.append(alias)
                    } else if alias.genericParameterClause != nil {
                        nested.insert(alias.name.text)
                    }
                } else if let value = member.decl.as(StructDeclSyntax.self) {
                    nested.insert(value.name.text)
                } else if let value = member.decl.as(EnumDeclSyntax.self) {
                    nested.insert(value.name.text)
                } else if let value = member.decl.as(ClassDeclSyntax.self) {
                    nested.insert(value.name.text)
                } else if let value = member.decl.as(ActorDeclSyntax.self) {
                    nested.insert(value.name.text)
                } else if let condition = member.decl.as(IfConfigDeclSyntax.self) {
                    for clause in condition.clauses {
                        guard case .decls(let inner) = clause.elements else { continue }
                        collect(inner, conditional: true, nested: &nested, aliases: &aliases)
                    }
                }
            }
        }

        static func expanded(_ type: TypeSyntax, in declaration: some DeclGroupSyntax) -> TypeSyntax {
            var aliases: [String: TypeSyntax] = [:]
            for member in declaration.memberBlock.members {
                if let alias = member.decl.as(TypeAliasDeclSyntax.self), alias.genericParameterClause == nil {
                    aliases[alias.name.text] = alias.initializer.value.trimmed
                }
            }
            guard !aliases.isEmpty else { return type }
            let owner = declaration.asProtocol((any NamedDeclSyntax).self)?.name.text
            var result = type
            for _ in 0...aliases.count {
                result = Expansion(aliases, owner: owner).rewrite(result).cast(TypeSyntax.self)
            }
            return result
        }

        static func references(in type: TypeSyntax, to names: Set<String>, through owner: String?) -> Set<String> {
            final class References: SyntaxVisitor {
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
            let visitor = References(names, owner: owner)
            visitor.walk(type)
            return visitor.found
        }

        private final class Expansion: SyntaxRewriter {
            let aliases: [String: TypeSyntax]
            let owner: String?

            init(_ aliases: [String: TypeSyntax], owner: String?) {
                self.aliases = aliases
                self.owner = owner
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: IdentifierTypeSyntax) -> TypeSyntax {
                if node.moduleSelector == nil, node.genericArgumentClause == nil, let value = aliases[node.name.text] {
                    return grouped(value)
                        .with(\.leadingTrivia, node.leadingTrivia)
                        .with(\.trailingTrivia, node.trailingTrivia)
                }
                return super.visit(node)
            }

            override func visit(_ node: MemberTypeSyntax) -> TypeSyntax {
                if let base = node.baseType.as(IdentifierTypeSyntax.self), base.moduleSelector == nil,
                    base.name.text == "Self" || base.name.text == owner, node.genericArgumentClause == nil,
                    let value = aliases[node.name.text]
                {
                    return grouped(value)
                        .with(\.leadingTrivia, node.leadingTrivia)
                        .with(\.trailingTrivia, node.trailingTrivia)
                }
                return super.visit(node)
            }

            private func grouped(_ value: TypeSyntax) -> TypeSyntax {
                guard
                    value.is(FunctionTypeSyntax.self) || value.is(CompositionTypeSyntax.self)
                        || value.is(SomeOrAnyTypeSyntax.self) || value.is(AttributedTypeSyntax.self)
                else { return value }
                return TypeSyntax(TupleTypeSyntax(elements: [TupleTypeElementSyntax(type: value)]))
            }
        }
    }
#endif
