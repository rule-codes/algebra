#if Shape || Syntax
    extension Algebra.Shape {
        public enum Program {}
    }

    extension Algebra.Shape.Program {
        public static func monadic(
            _ signature: Algebra.Shape.Signature,
            returning result: Algebra.Shape.Expression,
            variable: Algebra.Shape.Variable
        ) throws(Algebra.Shape.Failure) -> Algebra.Shape.Recursion {
            guard
                signature.operations.allSatisfy({
                    !$0.input.variables.contains(variable)
                        && !$0.output.variables.contains(variable)
                })
            else {
                throw Algebra.Shape.Failure("program recursion must not capture an operation's sort variable")
            }
            return try .free(
                layer: signature.continuation(.variable(variable)),
                variable: variable,
                returning: result
            )
        }

        public static func interaction(
            _ signature: Algebra.Shape.Signature,
            returning result: Algebra.Shape.Expression,
            variable: Algebra.Shape.Variable
        ) throws(Algebra.Shape.Failure) -> Algebra.Shape.Recursion {
            let finite = try monadic(signature, returning: result, variable: variable)
            return try Algebra.Shape.Recursion(
                .greatest,
                variable: variable,
                body: .sum([finite.body, .variable(variable)])
            )
        }
    }
#endif
