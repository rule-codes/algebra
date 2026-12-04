#if Shape
    extension Algebra.Shape {
        public struct Batch: Equatable, Sendable {
            public let operations: [Operation]
            public let result: Expression
            public init(
                _ names: [String],
                in signature: Signature,
                returning result: Expression
            ) throws(Failure) {
                operations = try names.map { (name) throws(Failure) in
                    guard let operation = signature.operations.first(where: { $0.name == name })
                    else {
                        throw Failure("unknown operation in applicative batch")
                    }
                    return operation
                }
                self.result = result
            }
            public var inputs: Expression { .product(operations.map { $0.input }) }
            public var outputs: Expression { .product(operations.map { $0.output }) }
            public var expression: Expression {
                .product([inputs, .exponential(domain: outputs, codomain: result)])
            }
        }
    }
#endif
