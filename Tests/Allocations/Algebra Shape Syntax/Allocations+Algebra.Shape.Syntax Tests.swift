#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra_Shape_Syntax
    import Benchmark
    import Testing

    extension Allocations {
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let name: Swift.String = "a"
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shape: Algebra.Shape.Syntax.Expression = .parameter(Self.name)
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let forward: [Swift.String: Swift.String] = [Self.name: Self.name]
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let one: Swift.Int = 1
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let names: Swift.Set<Swift.String> = [Self.name]

        @Test
        func `Algebra.Shape.Syntax.Expression.algebra builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case is one heap value.
            Self.record("Algebra.Shape.Syntax.Expression.algebra", expected: 1) {
                Benchmark.consume(Self.shape.algebra)
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Expression.polarity(of:) reads its algebra expression`() {
            // CEILING: The syntax is turned into its algebra expression first, a tree of heap values.
            Self.record("Algebra.Shape.Syntax.Expression.polarity(of:)", expected: 1) {
                Benchmark.consume(Self.shape.polarity(of: Self.name))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Expression.isTraversable reads its algebra expression`() {
            // CEILING: The syntax is turned into its algebra expression first, a tree of heap values.
            Self.record("Algebra.Shape.Syntax.Expression.isTraversable", expected: 1) {
                Benchmark.consume(Self.shape.isTraversable)
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Expression.isPolynomial reads its algebra expression`() {
            // CEILING: The syntax is turned into its algebra expression first, a tree of heap values. The polynomial is built from it.
            Self.record("Algebra.Shape.Syntax.Expression.isPolynomial", expected: 2) {
                Benchmark.consume(Self.shape.isPolynomial)
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Expression.hasArrow reads its algebra expression`() {
            // CEILING: The syntax is turned into its algebra expression first, a tree of heap values.
            Self.record("Algebra.Shape.Syntax.Expression.hasArrow", expected: 1) {
                Benchmark.consume(Self.shape.hasArrow)
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Mapping.apply(_:to:forward:backward:) derives its plan and writes its text`() {
            // CEILING: The syntax is turned into its algebra expression first, a tree of heap values. The mapping plan is derived from it and the result is a string.
            Self.record("Algebra.Shape.Syntax.Mapping.apply(_:to:forward:backward:)", expected: 4) {
                do { Benchmark.consume(try Algebra.Shape.Syntax.Mapping.apply(Self.shape, to: Self.name, forward: Self.forward)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Traversal.interpret(_:value:parameter:constant:transform:collection:product:) derives its plan`() {
            // CEILING: The syntax is turned into its algebra expression first, a tree of heap values. The traversal plan is derived from it.
            Self.record("Algebra.Shape.Syntax.Traversal.interpret(_:value:parameter:constant:transform:collection:product:)", expected: 4) {
                do {
                    Benchmark.consume(
                        try Algebra.Shape.Syntax.Traversal.interpret(
                            Self.shape,
                            value: Self.name,
                            parameter: Self.name,
                            constant: { _, _ in Self.one },
                            transform: { _ in Self.one },
                            collection: { _, _, _, _ in Self.one },
                            product: { _, _, _ in Self.one }
                        )
                    )
                } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Traversal.interpret(_:value:parameters:constant:transform:collection:product:) derives its plan`() {
            // CEILING: The syntax is turned into its algebra expression first, a tree of heap values. The traversal plan is derived from it.
            Self.record("Algebra.Shape.Syntax.Traversal.interpret(_:value:parameters:constant:transform:collection:product:)", expected: 4) {
                do {
                    Benchmark.consume(
                        try Algebra.Shape.Syntax.Traversal.interpret(
                            Self.shape,
                            value: Self.name,
                            parameters: Self.names,
                            constant: { _, _ in Self.one },
                            transform: { _, _ in Self.one },
                            collection: { _, _, _, _ in Self.one },
                            product: { _, _, _ in Self.one }
                        )
                    )
                } catch {}
            }
        }
    }
#endif
