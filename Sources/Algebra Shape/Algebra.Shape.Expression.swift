#if Shape
    public import Algebra

    extension Algebra.Shape {
        public indirect enum Expression: Hashable, Sendable {
            case zero
            case unit
            case atom(Atom)
            case variable(Variable)
            case sum([Expression])
            case product([Expression])
            case exponential(domain: Expression, codomain: Expression)
            case list(Expression)
            case effect(Atom, Expression)
            case opaque(Atom, Set<Variable>)

            public static func optional(_ value: Self) -> Self { .sum([.unit, value]) }

            public func polarity(of variable: Variable) -> Polarity {
                switch self {
                case .zero, .unit, .atom: return []
                case .variable(let found): return found == variable ? .positive : []

                case .sum(let values), .product(let values):
                    return values.reduce([]) { $0.union($1.polarity(of: variable)) }

                case .exponential(let domain, let codomain):
                    return domain.polarity(of: variable).reversed.union(codomain.polarity(of: variable))

                case .list(let value): return value.polarity(of: variable)
                case .effect(_, let value): return value.variables.contains(variable) ? .unknown : []
                case .opaque(_, let variables): return variables.contains(variable) ? .unknown : []
                }
            }

            public var variables: Set<Variable> {
                switch self {
                case .zero, .unit, .atom: return []
                case .variable(let value): return [value]

                case .sum(let values), .product(let values):
                    return values.reduce([]) { $0.union($1.variables) }

                case .exponential(let domain, let codomain):
                    return domain.variables.union(codomain.variables)

                case .list(let value), .effect(_, let value): return value.variables
                case .opaque(_, let values): return values
                }
            }

            public var hasExponential: Bool {
                switch self {
                case .exponential: return true

                case .sum(let values), .product(let values):
                    return values.contains { $0.hasExponential }

                case .list(let value), .effect(_, let value): return value.hasExponential
                default: return false
                }
            }
            @available(*, deprecated, renamed: "hasExponential")
            public var containsExponential: Bool { hasExponential }

            public func isStrictlyPositive(in variable: Variable) -> Bool {
                switch self {
                case .zero, .unit, .atom, .variable: return true

                case .sum(let values), .product(let values):
                    return values.allSatisfy { $0.isStrictlyPositive(in: variable) }

                case .list(let value): return value.isStrictlyPositive(in: variable)

                case .exponential(let domain, let codomain):
                    return !domain.variables.contains(variable)
                        && codomain.isStrictlyPositive(in: variable)

                case .effect(_, let value): return !value.variables.contains(variable)
                case .opaque(_, let variables): return !variables.contains(variable)
                }
            }

            public var isTraversable: Bool {
                switch self {
                case .zero, .unit, .atom, .variable: return true
                case .sum(let values), .product(let values): return values.allSatisfy { $0.isTraversable }
                case .list(let value): return value.isTraversable
                case .exponential, .effect, .opaque: return false
                }
            }

            public func substituting(_ substitutions: [Variable: Self]) throws(Failure) -> Self {
                switch self {
                case .variable(let value): return substitutions[value] ?? self

                case .sum(let values):
                    return .sum(try values.map { (value) throws(Failure) in try value.substituting(substitutions) })

                case .product(let values):
                    return .product(try values.map { (value) throws(Failure) in try value.substituting(substitutions) })

                case .exponential(let domain, let codomain):
                    return .exponential(
                        domain: try domain.substituting(substitutions),
                        codomain: try codomain.substituting(substitutions)
                    )

                case .list(let value): return .list(try value.substituting(substitutions))

                case .effect(let effect, let value):
                    return .effect(effect, try value.substituting(substitutions))

                case .opaque(_, let variables):
                    guard variables.isDisjoint(with: substitutions.keys) else {
                        throw Failure(
                            "substitution through an opaque constructor requires an explicit interpretation"
                        )
                    }
                    return self

                default: return self
                }
            }
        }
    }
#endif
