#if Shape
    extension Algebra.Shape {
        public struct Signature: Equatable, Sendable {
            public let operations: [Operation]
            public init(_ operations: [Operation]) throws(Failure) {
                guard Set(operations.map { $0.name }).count == operations.count else {
                    throw Failure("operation identities must be unique")
                }
                self.operations = operations
            }
            public var implementation: Expression { .product(operations.map { $0.implementation }) }
            public var request: Expression { .sum(operations.map { $0.input }) }
            public var exchanges: Expression {
                .sum(operations.map { .product([$0.input, $0.output]) })
            }
            public var requests: Expression { .list(request) }
            public func response(to operation: String) throws(Failure) -> Expression {
                guard let value = operations.first(where: { $0.name == operation }) else {
                    throw Failure("unknown operation `\(operation)`")
                }
                return value.output
            }
            public func continuation(_ result: Expression) -> Expression {
                .sum(operations.map { $0.continuation(result) })
            }
            public func machine(state: Expression) -> Expression {
                .product(
                    operations.map { operation in
                        let outcome = Expression.product([operation.output, state])
                        return .exponential(
                            domain: operation.input,
                            codomain: operation.effect.map { .effect($0, outcome) } ?? outcome
                        )
                    }
                )
            }
        }
    }
#endif
