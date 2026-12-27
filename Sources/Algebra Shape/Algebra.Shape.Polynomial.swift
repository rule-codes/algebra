#if Shape || Syntax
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
                case .sum(let values): self = .sum(try values.map { value throws(Failure) in try Self(value) })
                case .product(let values): self = .product(try values.map { value throws(Failure) in try Self(value) })

                default:
                    throw Failure(
                        "requires a finite polynomial; lists, functions, effects and opaque constructors need another construction"
                    )
                }
            }
        }
    }

    extension Algebra.Shape.Polynomial {
        public var expression: Algebra.Shape.Expression {
            switch self {
            case .zero: return .zero
            case .unit: return .unit
            case .atom(let value): return .atom(value)
            case .variable(let value): return .variable(value)
            case .sum(let values): return .sum(values.map { $0.expression })
            case .product(let values): return .product(values.map { $0.expression })
            }
        }

        public func derivative(withRespectTo variable: Algebra.Shape.Variable) -> Self {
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
            atoms: [Algebra.Shape.Atom: Cardinal] = [:],
            variables: [Algebra.Shape.Variable: Cardinal] = [:]
        ) throws(Algebra.Shape.Failure) -> Cardinal {
            func checked(_ value: Cardinal?) throws(Algebra.Shape.Failure) -> Cardinal {
                guard let value else {
                    throw Algebra.Shape.Failure(
                        "cardinality requires an interpretation for every sort"
                    )
                }
                guard Int(exactly: value) != nil else {
                    throw Algebra.Shape.Failure("finite cardinality exceeds Int")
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
                let counts = try values.map { value throws(Algebra.Shape.Failure) in
                    Int(clamping: try value.cardinality(atoms: atoms, variables: variables)).magnitude
                }
                if product && counts.contains(0) { return .zero }
                var total: UInt = product ? 1 : 0
                for next in counts {
                    let result =
                        product
                        ? total.multipliedReportingOverflow(by: next)
                        : total.addingReportingOverflow(next)
                    guard !result.overflow, result.partialValue <= Int.max.magnitude else { throw Algebra.Shape.Failure("finite cardinality exceeds Int") }
                    total = result.partialValue
                }
                return Cardinal(total)
            }
        }

        public func contexts(for variable: Algebra.Shape.Variable) throws(Algebra.Shape.Failure) -> [Context] {
            guard case .sum(let alternatives) = self else {
                throw Algebra.Shape.Failure("direct contexts require a sum of products")
            }
            var contexts: [Context] = []
            for (alternative, term) in alternatives.enumerated() {
                guard case .product(let fields) = term else {
                    throw Algebra.Shape.Failure("each constructor must be a product")
                }
                for (position, field) in fields.enumerated() {
                    if field == .variable(variable) {
                        contexts.append(
                            Context(
                                alternative: alternative,
                                position: position,
                                remainder: Array(fields[..<position] + fields.dropFirst(position + 1))
                            )
                        )
                        continue
                    }
                    guard !field.expression.variables.contains(variable) else {
                        throw Algebra.Shape.Failure("direct contexts do not support nested recursive positions")
                    }
                }
            }
            return contexts
        }
    }
#endif
