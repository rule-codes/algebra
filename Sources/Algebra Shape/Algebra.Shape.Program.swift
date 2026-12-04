#if Shape
    extension Algebra.Shape {
        public enum Program {
            public static func monadic(
                _ signature: Signature,
                returning result: Expression,
                variable: Variable
            ) throws(Failure) -> Recursion {
                guard
                    signature.operations.allSatisfy({
                        !$0.input.variables.contains(variable)
                            && !$0.output.variables.contains(variable)
                    })
                else {
                    throw Failure("program recursion must not capture an operation's sort variable")
                }
                return try .free(
                    layer: signature.continuation(.variable(variable)),
                    variable: variable,
                    returning: result
                )
            }

            public static func interaction(
                _ signature: Signature,
                returning result: Expression,
                variable: Variable
            ) throws(Failure) -> Recursion {
                let finite = try monadic(signature, returning: result, variable: variable)
                return try Recursion(
                    .greatest,
                    variable: variable,
                    body: .sum([finite.body, .variable(variable)])
                )
            }
        }
    }
#endif
