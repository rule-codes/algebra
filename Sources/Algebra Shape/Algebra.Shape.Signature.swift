#if Shape || Syntax
    extension Algebra.Shape {
        public struct Signature: Equatable, Sendable {
            public let operations: [Operation]
            public init(_ operations: [Operation]) throws(Failure) {
                for index in operations.indices where operations[..<index].contains(where: { $0.name == operations[index].name }) {
                    throw Failure("operation identities must be unique")
                }
                self.operations = operations
            }
        }
    }

    extension Algebra.Shape.Signature {
        public var implementation: Algebra.Shape.Expression { .product(operations.map { $0.implementation }) }
        public var request: Algebra.Shape.Expression { .sum(operations.map { $0.input }) }
        public var exchanges: Algebra.Shape.Expression {
            .sum(operations.map { .product([$0.input, $0.output]) })
        }
        public var requests: Algebra.Shape.Expression { .list(request) }
        public func response(to operation: String) throws(Algebra.Shape.Failure) -> Algebra.Shape.Expression {
            guard let value = operations.first(where: { $0.name == operation }) else {
                throw Algebra.Shape.Failure("unknown operation `\(operation)`")
            }
            return value.output
        }
        public func continuation(_ result: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .sum(operations.map { $0.continuation(result) })
        }
        public func machine(state: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .product(
                operations.map { operation in
                    let outcome = Algebra.Shape.Expression.product([operation.output, state])
                    return .exponential(
                        domain: operation.input,
                        codomain: operation.effect.map { .effect($0, outcome) } ?? outcome
                    )
                }
            )
        }
    }

    extension Algebra.Shape.Signature: Swift.Hashable {}
#endif
