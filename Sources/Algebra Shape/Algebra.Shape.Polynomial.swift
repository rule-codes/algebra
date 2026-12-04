#if Shape
    extension Algebra.Shape {
        public indirect enum Polynomial: Hashable, Sendable {
            case zero
            case unit
            case atom(Atom)
            case variable(Variable)
            case sum([Polynomial])
            case product([Polynomial])

            public init(_ expression: Expression) throws(Failure) {
                switch expression {
                case .zero: self = .zero
                case .unit: self = .unit
                case .atom(let atom): self = .atom(atom)
                case .variable(let variable): self = .variable(variable)
                case .sum(let values): self = .sum(try values.map { (value) throws(Failure) in try Self(value) })
                case .product(let values): self = .product(try values.map { (value) throws(Failure) in try Self(value) })

                default:
                    throw Failure(
                        "requires a finite polynomial; lists, functions, effects and opaque constructors need another construction"
                    )
                }
            }

            public var expression: Expression {
                switch self {
                case .zero: return .zero
                case .unit: return .unit
                case .atom(let value): return .atom(value)
                case .variable(let value): return .variable(value)
                case .sum(let values): return .sum(values.map { $0.expression })
                case .product(let values): return .product(values.map { $0.expression })
                }
            }

            public func derivative(withRespectTo variable: Variable) -> Self {
                switch self {
                case .zero, .unit, .atom: return .zero
                case .variable(let found): return found == variable ? .unit : .zero

                case .sum(let values):
                    return .sum(values.map { $0.derivative(withRespectTo: variable) })

                case .product(let values):
                    return .sum(
                        values.indices.map { hole in
                            .product(
                                values.enumerated().map { index, value in
                                    index == hole ? value.derivative(withRespectTo: variable) : value
                                }
                            )
                        }
                    )
                }
            }

            public func cardinality(
                atoms: [Atom: Cardinal] = [:],
                variables: [Variable: Cardinal] = [:]
            ) throws(Failure) -> Cardinal {
                func checked(_ value: Cardinal?) throws(Failure) -> Cardinal {
                    guard let value else {
                        throw Failure(
                            "cardinality requires an interpretation for every sort"
                        )
                    }
                    return value
                }
                switch self {
                case .zero: return .zero
                case .unit: return .one
                case .atom(let atom): return try checked(atoms[atom])
                case .variable(let variable): return try checked(variables[variable])

                case .sum(let values), .product(let values):
                    let product: Bool
                    product = if case .product = self { true } else { false }
                    var total = product ? 1 : 0
                    for value in values {
                        guard let next = Int(exactly: try value.cardinality(atoms: atoms, variables: variables)) else {
                            throw Failure("finite cardinality exceeds Int")
                        }
                        let result =
                            product
                            ? total.multipliedReportingOverflow(by: next)
                            : total.addingReportingOverflow(next)
                        guard !result.overflow else { throw Failure("finite cardinality exceeds Int") }
                        total = result.partialValue
                    }
                    return Cardinal(UInt(total))
                }
            }

            public struct Context: Hashable, Sendable {
                public let alternative: Int
                public let position: Int
                public let remainder: [Polynomial]
            }

            public func contexts(for variable: Variable) throws(Failure) -> [Context] {
                guard case .sum(let alternatives) = self else {
                    throw Failure("direct contexts require a sum of products")
                }
                var contexts: [Context] = []
                for (alternative, term) in alternatives.enumerated() {
                    guard case .product(let fields) = term else {
                        throw Failure("each constructor must be a product")
                    }
                    for (position, field) in fields.enumerated() {
                        if field == .variable(variable) {
                            contexts.append(
                                Context(
                                    alternative: alternative,
                                    position: position,
                                    remainder: fields.enumerated().filter { $0.offset != position }
                                        .map { $0.element }
                                )
                            )
                            continue
                        }
                        guard !field.expression.variables.contains(variable) else {
                            throw Failure("direct contexts do not support nested recursive positions")
                        }
                    }
                }
                return contexts
            }
        }
    }
#endif
