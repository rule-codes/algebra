#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public enum Recursion {}

    }

    extension Algebra.Shape.Syntax.Recursion {
        public static func access(of declaration: some DeclGroupSyntax) -> String {
            declaration.modifiers.contains { $0.name.tokenKind == .keyword(.public) }
                ? "public "
                : declaration.modifiers.contains { $0.name.text == "package" } ? "package " : ""
        }

        public static func elements(
            of declaration: EnumDeclSyntax
        ) -> [EnumCaseElementSyntax] {
            declaration.memberBlock.members
                .compactMap { $0.decl.as(EnumCaseDeclSyntax.self) }
                .flatMap(\.elements)
        }

        public static func parameters(
            of element: EnumCaseElementSyntax
        ) -> [EnumCaseParameterSyntax] {
            Array(element.parameterClause?.parameters ?? [])
        }

        public static func arguments(
            of parameters: [EnumCaseParameterSyntax]
        ) -> String {
            parameters.enumerated().map { index, parameter in
                guard let label = label(of: parameter) else { return "value\(index)" }
                return "\(label): value\(index)"
            }.joined(separator: ", ")
        }

        public static func label(
            of parameter: EnumCaseParameterSyntax
        ) -> String? {
            guard let label = parameter.firstName, label.text != "_" else { return nil }
            return label.trimmedDescription
        }
    }

    extension Algebra.Shape.Syntax.Recursion {
        public static func isRecursive(_ type: TypeSyntax, in declaration: EnumDeclSyntax) -> Bool {
            let text = Algebra.Shape.Syntax.Member.expanded(type, in: declaration).trimmedDescription
            let parameters = declaration.genericParameterClause?.parameters.map(\.name.text) ?? []
            let applied =
                declaration.name.text
                + (parameters.isEmpty ? "" : "<" + parameters.joined(separator: ",") + ">")
            return text == "Self" || text == declaration.name.text || text.filter { !$0.isWhitespace } == applied
        }

        private static func isConditionalCase(_ declaration: DeclSyntax) -> Bool {
            guard let condition = declaration.as(IfConfigDeclSyntax.self) else { return false }
            return condition.clauses.contains { clause in
                guard case .decls(let members) = clause.elements else { return false }
                return members.contains { $0.decl.is(EnumCaseDeclSyntax.self) || isConditionalCase($0.decl) }
            }
        }
        public static func hasConditionalCases(_ declaration: EnumDeclSyntax) -> Bool {
            declaration.memberBlock.members.contains { isConditionalCase($0.decl) }
        }
        public static func validate(_ declaration: EnumDeclSyntax) throws(Algebra.Shape.Failure) {
            guard
                declaration.genericParameterClause?.parameters.allSatisfy({ $0.inheritedType == nil })
                    ?? true,
                declaration.genericWhereClause == nil
            else {
                throw Algebra.Shape.Failure(
                    "recursive derivation requires unconstrained regular type parameters"
                )
            }
            guard !hasConditionalCases(declaration) else {
                throw Algebra.Shape.Failure("does not support enum cases inside `#if`")
            }
            let names = elements(of: declaration).map(\.name.text)
            guard Set(names).count == names.count else {
                throw Algebra.Shape.Failure("does not support two enum cases of one name")
            }
            for item in elements(of: declaration) {
                for parameter in parameters(of: item) {
                    let text = parameter.type.trimmedDescription
                    let mentionsSelf = mentions(
                        ["Self", declaration.name.text],
                        in: Algebra.Shape.Syntax.Member.expanded(parameter.type, in: declaration)
                    )
                    if mentionsSelf && !isRecursive(parameter.type, in: declaration) {
                        throw Algebra.Shape.Failure(
                            "recursive occurrences must be direct regular payloads of Self, not `\(text)`; nested, nonuniform, and mutually recursive forms require an explicit derivation"
                        )
                    }
                }
            }
        }
    }

    extension Algebra.Shape.Syntax.Recursion {
        private static func mentions(_ names: Set<String>, in type: TypeSyntax) -> Bool {
            final class Mentions: SyntaxVisitor {
                let names: Set<String>
                var found = false
                init(_ names: Set<String>) {
                    self.names = names
                    super.init(viewMode: .sourceAccurate)
                }
                override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
                    if node.moduleSelector?.moduleName.text != "Swift" && names.contains(node.name.text) { found = true }
                    return .visitChildren
                }
                override func visit(_ node: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
                    if node.baseType.trimmedDescription != "Swift" && names.contains(node.name.text) { found = true }
                    return .visitChildren
                }
            }
            let visitor = Mentions(names)
            visitor.walk(type)
            return visitor.found
        }
    }

    extension Algebra.Shape.Syntax.Recursion {
        public static func validate(namespace declaration: some DeclGroupSyntax) throws(Algebra.Shape.Failure) {
            let declarations = declaration.memberBlock.members.compactMap {
                $0.decl.as(EnumDeclSyntax.self)
            }
            let names = Set(declarations.map(\.name.text))
            let owner = declaration.asProtocol((any NamedDeclSyntax).self)?.name.text
            var graph: [String: Set<String>] = [:]
            for enumeration in declarations {
                graph[enumeration.name.text] = Set(
                    elements(of: enumeration).flatMap { parameters(of: $0) }.flatMap {
                        Algebra.Shape.Syntax.Member.references(in: $0.type, to: names, through: owner)
                    }
                ).subtracting([enumeration.name.text])
            }
            func reaches(_ current: String, target: String, visited: Set<String>) -> Bool {
                if current == target { return true }
                guard !visited.contains(current) else { return false }
                return graph[current]?.contains {
                    reaches($0, target: target, visited: visited.union([current]))
                } == true
            }
            for (name, referenced) in graph {
                if referenced.contains(where: { reaches($0, target: name, visited: []) }) {
                    throw Algebra.Shape.Failure(
                        "mutually recursive enums require an explicit multi-sorted fixed-point representation"
                    )
                }
            }
        }
    }

    extension Algebra.Shape.Syntax.Recursion {
        public static func polynomial(
            of declaration: EnumDeclSyntax,
            variable: Algebra.Shape.Variable
        ) throws(Algebra.Shape.Failure) -> Algebra.Shape.Polynomial {
            try validate(declaration)
            return .sum(
                elements(of: declaration).map { item in
                    .product(
                        parameters(of: item).map { parameter in
                            isRecursive(parameter.type, in: declaration)
                                ? .variable(variable)
                                : .atom(.init(parameter.type.trimmedDescription, scope: ["Swift"]))
                        }
                    )
                }
            )
        }
    }
#endif
