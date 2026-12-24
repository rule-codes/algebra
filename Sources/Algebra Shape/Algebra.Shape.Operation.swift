#if Shape || Syntax
    extension Algebra.Shape {
        public struct Operation: Equatable, Sendable {
            public let name: String
            public let input: Expression
            public let output: Expression
            public let effect: Atom?
            public init(_ name: String, input: Expression, output: Expression, effect: Atom? = nil) {
                self.name = name
                self.input = input
                self.output = output
                self.effect = effect
            }
        }
    }

    extension Algebra.Shape.Operation {
        public var implementation: Algebra.Shape.Expression {
            .exponential(domain: input, codomain: effect.map { .effect($0, output) } ?? output)
        }
        public func continuation(_ result: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .product([input, .exponential(domain: output, codomain: result)])
        }
    }

    extension Algebra.Shape.Operation: Swift.Hashable {}
#endif
