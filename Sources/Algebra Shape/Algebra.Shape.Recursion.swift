#if Shape
    extension Algebra.Shape {
        public struct Recursion: Equatable, Sendable {
            public let kind: Fixpoint
            public let variable: Variable
            public let body: Expression
            public init(_ kind: Fixpoint, variable: Variable, body: Expression) throws(Failure) {
                guard body.isStrictlyPositive(in: variable) else {
                    throw Failure(
                        "recursive carrier requires a strictly positive, known action in its bound variable"
                    )
                }
                self.kind = kind
                self.variable = variable
                self.body = body
            }
            public static func free(
                layer: Expression,
                variable: Variable,
                returning result: Expression
            ) throws(Failure) -> Self {
                guard !result.variables.contains(variable) else {
                    throw Failure("free carrier would capture the result variable")
                }
                return try Self(.least, variable: variable, body: .sum([result, layer]))
            }
            public static func cofree(
                layer: Expression,
                variable: Variable,
                observing result: Expression
            ) throws(Failure) -> Self {
                guard !result.variables.contains(variable) else {
                    throw Failure("cofree carrier would capture the observation variable")
                }
                return try Self(.greatest, variable: variable, body: .product([result, layer]))
            }
        }
    }
#endif
