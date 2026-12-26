#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public indirect enum Expression {
            case constant(TypeSyntax)
            case parameter(String)
            case array(Algebra.Shape.Syntax.Expression)
            case optional(Algebra.Shape.Syntax.Expression)
            case tuple([Coordinate])
            case arrow([Algebra.Shape.Syntax.Expression], Algebra.Shape.Syntax.Expression)
            case unsupported(TypeSyntax, Set<String>)

            public init(_ written: TypeSyntax, parameters: Set<String>) {
                let syntax =
                    written.as(ImplicitlyUnwrappedOptionalTypeSyntax.self).map {
                        TypeSyntax(OptionalTypeSyntax(wrappedType: $0.wrappedType.trimmed))
                    } ?? written
                let references = Self.references(in: syntax, parameters: parameters)
                guard !references.isEmpty else {
                    self = .constant(syntax)
                    return
                }
                if let identifier = syntax.as(IdentifierTypeSyntax.self),
                    identifier.genericArgumentClause == nil, identifier.moduleSelector == nil,
                    parameters.contains(identifier.name.text)
                {
                    self = .parameter(identifier.name.text)
                    return
                }
                if let array = syntax.as(ArrayTypeSyntax.self) {
                    self = .array(Self(array.element, parameters: parameters))
                    return
                }
                if let optional = syntax.as(OptionalTypeSyntax.self) {
                    self = .optional(Self(optional.wrappedType, parameters: parameters))
                    return
                }
                if let tuple = syntax.as(TupleTypeSyntax.self) {
                    if tuple.elements.count == 1, let element = tuple.elements.first,
                        element.firstName == nil
                    {
                        self = Self(element.type, parameters: parameters)
                        return
                    }
                    self = .tuple(
                        tuple.elements.map {
                            .init(
                                label: $0.firstName?.text,
                                type: Self($0.type, parameters: parameters)
                            )
                        }
                    )
                    return
                }
                if let arrow = syntax.as(FunctionTypeSyntax.self), arrow.effectSpecifiers == nil,
                    arrow.parameters.allSatisfy({
                        $0.ellipsis == nil && !$0.type.is(AttributedTypeSyntax.self)
                    })
                {
                    self = .arrow(
                        arrow.parameters.map { Self($0.type, parameters: parameters) },
                        Self(arrow.returnClause.type, parameters: parameters)
                    )
                    return
                }
                let name: String?
                let arguments: GenericArgumentListSyntax?
                if let identifier = syntax.as(IdentifierTypeSyntax.self),
                    identifier.moduleSelector.map({ $0.moduleName.text == "Swift" }) ?? true
                {
                    name = identifier.name.text
                    arguments = identifier.genericArgumentClause?.arguments
                } else if let member = syntax.as(MemberTypeSyntax.self),
                    member.baseType.trimmedDescription == "Swift"
                {
                    name = member.name.text
                    arguments = member.genericArgumentClause?.arguments
                } else {
                    name = nil
                    arguments = nil
                }
                if let arguments, arguments.count == 1,
                    let argument = arguments.first?.argument.as(TypeSyntax.self)
                {
                    if name == "Array" {
                        self = .array(Self(argument, parameters: parameters))
                        return
                    }
                    if name == "Optional" {
                        self = .optional(Self(argument, parameters: parameters))
                        return
                    }
                }
                self = .unsupported(syntax, references)
            }
        }

    }

    extension Algebra.Shape.Syntax.Expression {

        public var algebra: Algebra.Shape.Expression {
            switch self {
            case .constant(let syntax): return .atom(.init(syntax.trimmedDescription, scope: ["Swift"]))
            case .parameter(let name): return .variable(.init(name))
            case .array(let element): return .list(element.algebra)
            case .optional(let element): return .optional(element.algebra)
            case .tuple(let coordinates): return .product(coordinates.map { $0.type.algebra })

            case .arrow(let inputs, let output):
                return .exponential(domain: .product(inputs.map(\.algebra)), codomain: output.algebra)

            case .unsupported(let syntax, let names):
                return .opaque(
                    .init(syntax.trimmedDescription, scope: ["Swift"]),
                    Set(names.map(Algebra.Shape.Variable.init))
                )
            }
        }

        public func polarity(of parameter: String) -> Algebra.Shape.Polarity {
            algebra.polarity(of: .init(parameter))
        }
        public var hasArrow: Bool { algebra.hasExponential }
        public var isTraversable: Bool { algebra.isTraversable }
        public var isPolynomial: Bool {
            do {
                _ = try Algebra.Shape.Polynomial(algebra)
                return true
            } catch {
                return false
            }
        }

        public var diagnostic: String? {
            switch self {
            case .unsupported(let syntax, _):
                return
                    "unsupported type constructor, effect, or ownership in `\(syntax.trimmedDescription)`; supply an explicit implementation"

            case .array(let element), .optional(let element): return element.diagnostic
            case .tuple(let fields): return fields.compactMap { $0.type.diagnostic }.first

            case .arrow(let inputs, let output):
                return (inputs + [output]).compactMap(\.diagnostic).first

            default: return nil
            }
        }
    }

    extension Algebra.Shape.Syntax.Expression {
        public func spelling(replacing parameters: [String: String]) -> String {
            switch self {
            case .constant(let type), .unsupported(let type, _):
                Renaming(parameters).rewrite(type).trimmedDescription

            case .parameter(let name): parameters[name] ?? name
            case .array(let element): "[\(element.spelling(replacing: parameters))]"
            case .optional(let element): "(\(element.spelling(replacing: parameters)))?"

            case .tuple(let coordinates):
                "("
                    + coordinates.map { coordinate in
                        (coordinate.label.map { $0 == "_" ? "" : "\($0): " } ?? "")
                            + coordinate.type.spelling(replacing: parameters)
                    }.joined(separator: ", ") + ")"

            case .arrow(let inputs, let output):
                "(" + inputs.map { $0.spelling(replacing: parameters) }.joined(separator: ", ")
                    + ") -> " + output.spelling(replacing: parameters)
            }
        }
    }

    extension Algebra.Shape.Syntax.Expression {
        private final class Renaming: SyntaxRewriter {
            let parameters: [String: String]

            init(_ parameters: [String: String]) {
                self.parameters = parameters
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: IdentifierTypeSyntax) -> TypeSyntax {
                if node.moduleSelector == nil, node.genericArgumentClause == nil,
                    let renamed = parameters[node.name.text]
                {
                    return TypeSyntax(
                        node.with(
                            \.name,
                            .identifier(renamed, leadingTrivia: node.name.leadingTrivia, trailingTrivia: node.name.trailingTrivia)
                        )
                    )
                }
                return super.visit(node)
            }
        }
    }

    extension Algebra.Shape.Syntax.Expression {
        public static func references(in syntax: TypeSyntax, parameters: Set<String>) -> Set<String> {
            final class References: SyntaxVisitor {
                let parameters: Set<String>
                var names: Set<String> = []
                init(_ parameters: Set<String>) {
                    self.parameters = parameters
                    super.init(viewMode: .sourceAccurate)
                }
                override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
                    if node.moduleSelector == nil && parameters.contains(node.name.text) {
                        names.insert(node.name.text)
                    }
                    return .visitChildren
                }
            }
            let visitor = References(parameters)
            visitor.walk(syntax)
            return visitor.names
        }
    }

    extension Algebra.Shape.Syntax.Expression: Swift.Sendable {}

    extension Algebra.Shape.Syntax.Expression: Swift.Equatable {}
    extension Algebra.Shape.Syntax.Expression: Swift.Hashable {}
#endif
