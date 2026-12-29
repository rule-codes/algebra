#if Syntax
    import SwiftSyntax
    import Algebra_Shape

    extension Algebra.Shape.Syntax.Member {
        struct Scope {
            private let owner: String?
            private let aliases: [String: TypeSyntax]
            private var nested: Set<String> = []

            init(_ declaration: some DeclGroupSyntax) {
                owner = declaration.asProtocol((any NamedDeclSyntax).self)?.name.text
                var aliases: [String: TypeSyntax] = [:]
                for member in declaration.memberBlock.members {
                    if let alias = member.decl.as(TypeAliasDeclSyntax.self), alias.genericParameterClause == nil {
                        aliases[alias.name.text] = alias.initializer.value.trimmed
                    }
                }
                self.aliases = aliases
                var conditional: [TypeAliasDeclSyntax] = []
                Self.collect(declaration.memberBlock.members, conditional: false, nested: &nested, aliases: &conditional)
                guard !conditional.isEmpty else { return }
                let parameters =
                    declaration.asProtocol((any WithGenericParametersSyntax).self)?.genericParameterClause?.parameters
                    .map(\.name.text) ?? []
                let dependent = Set(parameters + ["Self", owner].compactMap { $0 })
                    .union(nested)
                    .union(conditional.map(\.name.text))
                for alias in conditional
                where alias.genericParameterClause != nil
                    || !Algebra.Shape.Syntax.Member.references(in: expanded(alias.initializer.value), to: dependent, through: owner).isEmpty
                {
                    nested.insert(alias.name.text)
                }
            }
        }
    }

    extension Algebra.Shape.Syntax.Member.Scope {
        func expanded(_ type: TypeSyntax) -> TypeSyntax {
            guard !aliases.isEmpty else { return type }
            var result = type
            for _ in 0...aliases.count {
                result = Expansion(aliases, owner: owner).visit(result)
            }
            return result
        }

        func resolving(_ type: TypeSyntax) throws(Algebra.Shape.Failure) -> TypeSyntax {
            let result = expanded(type)
            guard !nested.isEmpty else { return result }
            let refused = Algebra.Shape.Syntax.Member.references(in: result, to: nested, through: owner)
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
                        if case .decls(let inner) = clause.elements {
                            collect(inner, conditional: true, nested: &nested, aliases: &aliases)
                        }
                    }
                }
            }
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
