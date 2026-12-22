#if Shape || Syntax
    extension Algebra.Shape {
        public enum Construction {}
    }

    extension Algebra.Shape.Construction {
        public static func predicate(on value: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .exponential(domain: value, codomain: .sum([.unit, .unit]))
        }
        public static func reader(environment: Algebra.Shape.Expression, value: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .exponential(domain: environment, codomain: value)
        }
        public static func state(_ state: Algebra.Shape.Expression, value: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .exponential(domain: state, codomain: .product([value, state]))
        }
        public static func writer(output: Algebra.Shape.Expression, value: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .product([value, output])
        }
        public static func exception(failure: Algebra.Shape.Expression, value: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .sum([failure, value])
        }
        public static func continuation(answer: Algebra.Shape.Expression, value: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .exponential(domain: .exponential(domain: value, codomain: answer), codomain: answer)
        }
        public static func retaining(
            state: Algebra.Shape.Expression,
            failure: Algebra.Shape.Expression,
            value: Algebra.Shape.Expression
        ) -> Algebra.Shape.Expression {
            .exponential(domain: state, codomain: .product([.sum([failure, value]), state]))
        }
        public static func discarding(
            state: Algebra.Shape.Expression,
            failure: Algebra.Shape.Expression,
            value: Algebra.Shape.Expression
        ) -> Algebra.Shape.Expression {
            .exponential(domain: state, codomain: .sum([failure, .product([value, state])]))
        }
    }
#endif
