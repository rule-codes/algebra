#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public struct Properties {

            public let declaration: StructDeclSyntax
            public let fields: [Field]
            public let diagnostics: [String]
            public let hasCustomInitializer: Bool

            public init(_ declaration: StructDeclSyntax, memberwise initializer: Initializer = .waived) {
                let requiresMemberwise = initializer == .required
                self.declaration = declaration
                var fields: [Field] = []
                var reasons: [String] = []
                hasCustomInitializer = declaration.memberBlock.members.contains {
                    Self.declaresInitializer($0.decl)
                }
                if requiresMemberwise && hasCustomInitializer {
                    reasons.append(
                        "requires the synthesized memberwise initializer; structs with custom initializers must define their derivation explicitly"
                    )
                }
                if declaration.memberBlock.members.contains(where: { Self.isConditionalStorage($0.decl) }) {
                    reasons.append("does not support stored properties inside `#if`")
                }
                for member in declaration.memberBlock.members {
                    guard let variable = member.decl.as(VariableDeclSyntax.self),
                        !variable.modifiers.contains(where: {
                            ["static", "class"].contains($0.name.text)
                        })
                    else { continue }
                    let isLazy = variable.modifiers.contains(where: { $0.name.text == "lazy" })
                    let bindings = Array(variable.bindings)
                    for (index, binding) in bindings.enumerated() {
                        if binding.accessorBlock != nil {
                            if Self.isObserved(binding) {
                                reasons.append("does not support observed stored properties")
                            }
                            continue
                        }
                        guard let identifier = binding.pattern.as(IdentifierPatternSyntax.self) else {
                            reasons.append(
                                "requires each stored instance property to use a simple identifier pattern"
                            )
                            continue
                        }
                        let name = identifier.identifier.text
                        guard let type = Self.annotation(of: bindings[index...]) else {
                            reasons.append(
                                "requires stored property `\(name)` to have an explicit type annotation"
                            )
                            continue
                        }
                        if isLazy {
                            reasons.append("does not support lazy stored property `\(name)`")
                            continue
                        }
                        if requiresMemberwise && variable.bindingSpecifier.tokenKind == .keyword(.let)
                            && binding.initializer != nil
                        {
                            reasons.append(
                                "does not support initialized constant `\(name)` because it is not a memberwise initializer parameter"
                            )
                            continue
                        }
                        fields.append(
                            Field(declaration: variable, binding: binding, name: name, type: type)
                        )
                    }
                }
                self.fields = fields
                diagnostics = reasons
            }
        }

    }

    extension Algebra.Shape.Syntax.Properties {
        private static func isObserved(_ binding: PatternBindingSyntax) -> Bool {
            guard case .accessors(let accessors) = binding.accessorBlock?.accessors else { return false }
            return accessors.contains { ["willSet", "didSet"].contains($0.accessorSpecifier.text) }
        }

        private static func annotation(of bindings: ArraySlice<PatternBindingSyntax>) -> TypeSyntax? {
            for binding in bindings {
                if let annotation = binding.typeAnnotation { return annotation.type }
                guard binding.initializer == nil, binding.accessorBlock == nil else { return nil }
            }
            return nil
        }

        private static func declaresInitializer(_ declaration: DeclSyntax) -> Bool {
            if declaration.is(InitializerDeclSyntax.self) { return true }
            guard let condition = declaration.as(IfConfigDeclSyntax.self) else { return false }
            return condition.clauses.contains { clause in
                if case .decls(let members) = clause.elements, members.contains(where: { declaresInitializer($0.decl) }) {
                    return true
                }
                return false
            }
        }

        private static func isConditionalStorage(_ declaration: DeclSyntax) -> Bool {
            guard let condition = declaration.as(IfConfigDeclSyntax.self) else { return false }
            return condition.clauses.contains { clause in
                if case .decls(let members) = clause.elements, members.contains(where: { isStorage($0.decl) }) { return true }
                return false
            }
        }

        private static func isStorage(_ declaration: DeclSyntax) -> Bool {
            guard let variable = declaration.as(VariableDeclSyntax.self) else { return isConditionalStorage(declaration) }
            return !variable.modifiers.contains { ["static", "class"].contains($0.name.text) }
                && variable.bindings.contains { $0.accessorBlock == nil || isObserved($0) }
        }
    }

    extension Algebra.Shape.Syntax.Properties: Swift.Sendable {}

    extension Algebra.Shape.Syntax.Properties: Swift.Equatable {}
    extension Algebra.Shape.Syntax.Properties: Swift.Hashable {}
#endif
