#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public enum Recursion {}

    }

    extension Algebra.Shape.Syntax.Recursion {
        public static func access(of declaration: some DeclGroupSyntax, in lexicalContext: [Syntax] = []) -> String {
            let states: (DeclModifierSyntax) -> Bool = {
                $0.detail == nil && ["open", "public", "package", "internal", "fileprivate", "private"].contains($0.name.text)
            }
            let modifiers =
                declaration.modifiers.contains(where: states)
                ? declaration.modifiers
                : lexicalContext.first?.as(ExtensionDeclSyntax.self)?.modifiers ?? declaration.modifiers
            return modifiers.contains { $0.name.tokenKind == .keyword(.public) }
                ? "public "
                : modifiers.contains { $0.name.text == "package" } ? "package " : ""
        }

        public static func isUnavailable(_ element: EnumCaseElementSyntax) -> Bool {
            availabilities(of: element).lazy.map(\.arguments).contains { arguments in
                arguments.first?.argument.trimmedDescription == "*"
                    && arguments.contains { $0.argument.trimmedDescription == "unavailable" }
            }
        }

        public static func conditions(of element: EnumCaseElementSyntax) -> [String] {
            availabilities(of: element).compactMap { condition(of: $0.arguments) }
        }

        public static func introductions(of element: EnumCaseElementSyntax) -> [String] {
            availabilities(of: element).compactMap { availability in
                condition(of: availability.arguments).map { _ in availability.attribute.trimmedDescription }
            }
        }

        private static func condition(of arguments: AvailabilityArgumentListSyntax) -> String? {
            let texts = arguments.map { $0.argument.trimmedDescription }
            guard let first = texts.first, first != "*", first.lowercased() != "swift" else { return nil }
            if first.contains(where: \.isWhitespace) {
                return "#available(\(texts.joined(separator: ", ")))"
            }
            for argument in arguments.dropFirst() {
                guard case .availabilityLabeledArgument(let labeled) = argument.argument,
                    labeled.label.text == "introduced"
                else { continue }
                return "#available(\(first) \(labeled.value.trimmedDescription), *)"
            }
            return nil
        }

        private static func availabilities(
            of element: EnumCaseElementSyntax
        ) -> [(attribute: AttributeSyntax, arguments: AvailabilityArgumentListSyntax)] {
            guard let attributes = element.parent?.parent?.as(EnumCaseDeclSyntax.self)?.attributes else { return [] }
            return attributes.compactMap { attribute in
                guard case .attribute(let attribute) = attribute,
                    attribute.attributeName.trimmedDescription == "available",
                    case .availability(let arguments) = attribute.arguments
                else { return nil }
                return (attribute, arguments)
            }
        }

        public static func guarded(_ result: String, by element: EnumCaseElementSyntax) -> String {
            let conditions = conditions(of: element)
            guard !conditions.isEmpty else { return result }
            return """
                if \(conditions.joined(separator: ", ")) {
                    \(result)
                } else {
                    fatalError("the case \(element.name.trimmedDescription.filter { $0 != "`" }) is not available on this system")
                }
                """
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
                return "\(argument(label)): value\(index)"
            }.joined(separator: ", ")
        }

        static func argument(_ label: String) -> String {
            guard label.hasPrefix("`"), label.hasSuffix("`") else { return label }
            let bare = String(label.dropFirst().dropLast())
            let isWord =
                bare.first?.isNumber == false && bare.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
            return isWord && bare != "_" && bare != "inout" ? bare : label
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
            let text = unparenthesized(Algebra.Shape.Syntax.Member.expanded(type, in: declaration)).trimmedDescription
            let parameters = declaration.genericParameterClause?.parameters.map(\.name.text) ?? []
            let applied =
                declaration.name.text
                + (parameters.isEmpty ? "" : "<" + parameters.joined(separator: ",") + ">")
            return text == "Self" || text == declaration.name.text || text.filter { !$0.isWhitespace } == applied
        }

        private static func unparenthesized(_ type: TypeSyntax) -> TypeSyntax {
            let elements = type.as(TupleTypeSyntax.self)?.elements
            guard elements?.count == 1, let element = elements?.first, element.firstName == nil else { return type }
            return unparenthesized(element.type)
        }

        private static func isConditionalCase(_ declaration: DeclSyntax) -> Bool {
            guard let condition = declaration.as(IfConfigDeclSyntax.self) else { return false }
            return condition.clauses.contains { clause in
                if case .decls(let members) = clause.elements,
                    members.contains(where: { $0.decl.is(EnumCaseDeclSyntax.self) || isConditionalCase($0.decl) })
                {
                    return true
                }
                return false
            }
        }
        public static func hasConditionalCases(_ declaration: EnumDeclSyntax) -> Bool {
            declaration.memberBlock.members.contains { isConditionalCase($0.decl) }
        }
        public static func validate(
            _ declaration: EnumDeclSyntax,
            in lexicalContext: [Syntax]? = nil
        ) throws(Algebra.Shape.Failure) {
            let suppresses = declaration.inheritanceClause?.inheritedTypes.contains { $0.type.is(SuppressedTypeSyntax.self) }
            guard suppresses != true else {
                throw Algebra.Shape.Failure("does not support a type that suppresses `Copyable` or `Escapable`")
            }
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
                        declaration.name.text,
                        within: lexicalContext.map(path(of:)),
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
        private static func path(of lexicalContext: [Syntax]) -> [String] {
            lexicalContext.reversed().flatMap { node -> [String] in
                if let value = node.as(ExtensionDeclSyntax.self) { return components(of: value.extendedType) }
                return node.asProtocol((any NamedDeclSyntax).self).map { [$0.name.text] } ?? []
            }
        }

        private static func components(of type: TypeSyntax) -> [String] {
            if let member = type.as(MemberTypeSyntax.self) { return components(of: member.baseType) + [member.name.text] }
            return type.as(IdentifierTypeSyntax.self).map { [$0.name.text] } ?? []
        }

        private static func mentions(_ name: String, within path: [String]?, in type: TypeSyntax) -> Bool {
            let visitor = Mentions(name, path: path)
            visitor.walk(type)
            return visitor.found
        }

        private final class Mentions: SyntaxVisitor {
            let name: String
            let path: [String]?
            var scopes: Set<SyntaxIdentifier> = []
            var found = false
            init(_ name: String, path: [String]?) {
                self.name = name
                self.path = path
                super.init(viewMode: .sourceAccurate)
            }
            private func encloses(_ base: [String]) -> Bool {
                guard let path else { return base != ["Swift"] }
                guard !path.isEmpty, !base.isEmpty else { return false }
                return path.suffix(base.count).elementsEqual(base) || base.dropFirst().elementsEqual(path)
            }
            private func isItself(_ type: TypeSyntax) -> Bool {
                if let value = type.as(IdentifierTypeSyntax.self) {
                    return value.moduleSelector?.moduleName.text != "Swift"
                        && ["Self", name].contains(value.name.text)
                }
                return type.as(MemberTypeSyntax.self).map {
                    $0.name.text == name && encloses(Algebra.Shape.Syntax.Recursion.components(of: $0.baseType))
                } == true
            }
            override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
                if !scopes.contains(node.id) && isItself(TypeSyntax(node)) { found = true }
                return .visitChildren
            }
            override func visit(_ node: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
                if !scopes.contains(node.id) && isItself(TypeSyntax(node)) { found = true }
                if scopes.contains(node.id) || path != nil && isItself(node.baseType) { scopes.insert(node.baseType.id) }
                return .visitChildren
            }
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
            for declaration in declarations {
                let name = declaration.name.text
                if graph[name]?.contains(where: { reaches($0, target: name, visited: []) }) == true {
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
