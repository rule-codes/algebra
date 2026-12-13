#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra_Shape
    import Benchmark
    import Testing

    extension Allocations {
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let name: Swift.String = "a"
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let value: Algebra.Shape.Expression = .atom(Algebra.Shape.Atom(Self.name))
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let terms: [Algebra.Shape.Expression] = [.unit, Self.value]
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let variable: Algebra.Shape.Variable = Algebra.Shape.Variable(Self.name)
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let operation: Algebra.Shape.Operation = Algebra.Shape.Operation(Self.name, input: Self.value, output: Self.value)
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let fields: [Algebra.Shape.Record.Field] = [Algebra.Shape.Record.Field(Self.name, Self.value)]
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let operations: [Algebra.Shape.Operation] = [Self.operation]

        @Test
        func `Algebra.Shape.Construction.predicate(on:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Construction.predicate(on:)", expected: 2) {
                Benchmark.consume(Algebra.Shape.Construction.predicate(on: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Construction.reader(environment:value:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Construction.reader(environment:value:)", expected: 1) {
                Benchmark.consume(Algebra.Shape.Construction.reader(environment: Self.value, value: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Construction.state(_:value:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Construction.state(_:value:)", expected: 3) {
                Benchmark.consume(Algebra.Shape.Construction.state(Self.value, value: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Construction.writer(output:value:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Construction.writer(output:value:)", expected: 2) {
                Benchmark.consume(Algebra.Shape.Construction.writer(output: Self.value, value: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Construction.exception(failure:value:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Construction.exception(failure:value:)", expected: 2) {
                Benchmark.consume(Algebra.Shape.Construction.exception(failure: Self.value, value: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Construction.continuation(answer:value:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Construction.continuation(answer:value:)", expected: 2) {
                Benchmark.consume(Algebra.Shape.Construction.continuation(answer: Self.value, value: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Construction.retaining(state:failure:value:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Construction.retaining(state:failure:value:)", expected: 5) {
                Benchmark.consume(Algebra.Shape.Construction.retaining(state: Self.value, failure: Self.value, value: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Construction.discarding(state:failure:value:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Construction.discarding(state:failure:value:)", expected: 5) {
                Benchmark.consume(Algebra.Shape.Construction.discarding(state: Self.value, failure: Self.value, value: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Expression.optional(_:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Expression.optional(_:)", expected: 2) {
                Benchmark.consume(Algebra.Shape.Expression.optional(Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Isomorphism.distribution(_:over:) builds both sides and both terms`() {
            // CEILING: an isomorphism holds two expressions and two morphism terms, each a tree of heap values.
            Self.record("Algebra.Shape.Isomorphism.distribution(_:over:)", expected: 18) {
                Benchmark.consume(Algebra.Shape.Isomorphism.distribution(Self.value, over: Self.terms))
            }
        }

        @Test
        func `Algebra.Shape.Isomorphism.unit(_:) builds both sides and both terms`() {
            // CEILING: an isomorphism holds two expressions and two morphism terms, each a tree of heap values.
            Self.record("Algebra.Shape.Isomorphism.unit(_:)", expected: 7) {
                do { Benchmark.consume(try Algebra.Shape.Isomorphism.unit(Self.value)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Isomorphism.zero(_:) builds both sides and both terms`() {
            // CEILING: an isomorphism holds two expressions and two morphism terms, each a tree of heap values.
            Self.record("Algebra.Shape.Isomorphism.zero(_:)", expected: 7) {
                do { Benchmark.consume(try Algebra.Shape.Isomorphism.zero(Self.value)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Morphism.generator(_:domain:codomain:) builds its term`() {
            // CEILING: a morphism holds its term and its types, a tree of heap values.
            Self.record("Algebra.Shape.Morphism.generator(_:domain:codomain:)", expected: 1) {
                Benchmark.consume(Algebra.Shape.Morphism.generator(Algebra.Shape.Atom(Self.name), domain: Self.value, codomain: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Morphism.distribution(_:over:) builds its term`() {
            // CEILING: a morphism holds its term and its types, a tree of heap values.
            Self.record("Algebra.Shape.Morphism.distribution(_:over:)", expected: 9) {
                Benchmark.consume(Algebra.Shape.Morphism.distribution(Self.value, over: Self.terms))
            }
        }

        @Test
        func `Algebra.Shape.Morphism.factorization(_:from:) builds its term`() {
            // CEILING: a morphism holds its term and its types, a tree of heap values.
            Self.record("Algebra.Shape.Morphism.factorization(_:from:)", expected: 9) {
                Benchmark.consume(Algebra.Shape.Morphism.factorization(Self.value, from: Self.terms))
            }
        }

        @Test
        func `Algebra.Shape.Morphism.evaluation(domain:codomain:) builds its term`() {
            // CEILING: a morphism holds its term and its types, a tree of heap values.
            Self.record("Algebra.Shape.Morphism.evaluation(domain:codomain:)", expected: 3) {
                Benchmark.consume(Algebra.Shape.Morphism.evaluation(domain: Self.value, codomain: Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Operation.implementation builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Operation.implementation", expected: 1) {
                Benchmark.consume(Self.operation.implementation)
            }
        }

        @Test
        func `Algebra.Shape.Operation.continuation(_:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Operation.continuation(_:)", expected: 3) {
                Benchmark.consume(Self.operation.continuation(Self.value))
            }
        }

        @Test
        func `Algebra.Shape.Record.init(_:) keeps its fields`() {
            Self.record("Algebra.Shape.Record.init(_:)", expected: 0) {
                do { Benchmark.consume(try Algebra.Shape.Record(Self.fields)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Recursion.free(layer:variable:returning:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Recursion.free(layer:variable:returning:)", expected: 2) {
                do { Benchmark.consume(try Algebra.Shape.Recursion.free(layer: Self.value, variable: Self.variable, returning: Self.value)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Recursion.cofree(layer:variable:observing:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Recursion.cofree(layer:variable:observing:)", expected: 2) {
                do { Benchmark.consume(try Algebra.Shape.Recursion.cofree(layer: Self.value, variable: Self.variable, observing: Self.value)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Signature.init(_:) keeps its operations`() {
            Self.record("Algebra.Shape.Signature.init(_:)", expected: 0) {
                do { Benchmark.consume(try Algebra.Shape.Signature(Self.operations)) } catch {}
            }
        }
    }
#endif
