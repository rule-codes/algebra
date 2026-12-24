#if Shape || Syntax
    extension Algebra.Shape {
        public struct Recursion: Equatable, Sendable {
            public let kind: Kind
            public let variable: Variable
            public let body: Expression
            public init(_ kind: Kind, variable: Variable, body: Expression) throws(Failure) {
                guard body.isStrictlyPositive(in: variable) else {
                    throw Failure(
                        "recursive carrier requires a strictly positive, known action in its bound variable"
                    )
                }
                self.kind = kind
                self.variable = variable
                self.body = body
            }
        }
    }

    extension Algebra.Shape.Recursion {
        public static func free(
            layer: Algebra.Shape.Expression,
            variable: Algebra.Shape.Variable,
            returning result: Algebra.Shape.Expression
        ) throws(Algebra.Shape.Failure) -> Self {
            guard !result.variables.contains(variable) else {
                throw Algebra.Shape.Failure("free carrier would capture the result variable")
            }
            return try Self(.least, variable: variable, body: .sum([result, layer]))
        }
        public static func cofree(
            layer: Algebra.Shape.Expression,
            variable: Algebra.Shape.Variable,
            observing result: Algebra.Shape.Expression
        ) throws(Algebra.Shape.Failure) -> Self {
            guard !result.variables.contains(variable) else {
                throw Algebra.Shape.Failure("cofree carrier would capture the observation variable")
            }
            return try Self(.greatest, variable: variable, body: .product([result, layer]))
        }
    }

    extension Algebra.Shape.Recursion: Swift.Hashable {}
#endif
