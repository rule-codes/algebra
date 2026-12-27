#if Shape || Syntax
    extension Algebra.Shape.Program {
        public struct Batch: Equatable, Sendable {
            public let operations: [Algebra.Shape.Operation]
            public let result: Algebra.Shape.Expression
            public init(
                _ names: [String],
                in signature: Algebra.Shape.Signature,
                returning result: Algebra.Shape.Expression
            ) throws(Algebra.Shape.Failure) {
                let byName = signature.operations.reduce(
                    into: [String: Algebra.Shape.Operation](minimumCapacity: signature.operations.count)
                ) { $0[$1.name] = $1 }
                operations = try names.map { name throws(Algebra.Shape.Failure) in
                    guard let operation = byName[name]
                    else {
                        throw Algebra.Shape.Failure("unknown operation in applicative batch")
                    }
                    return operation
                }
                self.result = result
            }
        }
    }

    extension Algebra.Shape.Program.Batch {
        public var inputs: Algebra.Shape.Expression { .product(operations.map { $0.input }) }
        public var outputs: Algebra.Shape.Expression { .product(operations.map { $0.output }) }
        public var expression: Algebra.Shape.Expression {
            .product([inputs, .exponential(domain: outputs, codomain: result)])
        }
    }

    extension Algebra.Shape.Program.Batch: Swift.Hashable {}
#endif
