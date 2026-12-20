#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra
    import Benchmark
    import Testing

    extension Allocations {
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let elements: [Swift.Int] = [0, 1, 2, 3]
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let group: Algebra.Group<Swift.Int> = .init(
            identity: 0,
            combining: { $0 &+ $1 },
            inverting: { 0 &- $0 }
        )
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let semigroup: Algebra.Semigroup<Swift.Int> = Self.group.semigroup
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let additive: Algebra.Monoid<Swift.Int> = Self.group.monoid
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let integers: Algebra.Ring<Swift.Int> = .init(
            additive: .init(group: Self.group),
            multiplicative: .init(identity: 1, combining: { $0 &* $1 })
        )
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let module: Algebra.Module<Swift.Int, Swift.Int> = .init(
            scalars: Self.integers,
            vectors: .init(group: Self.group),
            scaling: { $0 &* $1 }
        )
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let field: Algebra.Field<Swift.Double> = .init(
            additive: .init(group: .init(identity: 0, combining: { $0 + $1 }, inverting: { -$0 })),
            multiplicative: .init(monoid: .init(identity: 1, combining: { $0 * $1 })),
            reciprocal: { element throws(Algebra.Field<Swift.Double>.Error) in
                guard element != 0 else { throw .nonInvertible }
                return 1 / element
            }
        )
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let reals: [Swift.Double] = [1, 2, 4]

        @Test
        func `Algebra.Law.Action.identity(of:over:) holds`() {
            Self.record("Algebra.Law.Action.identity(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Action.identity(of: Self.module, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Annihilation.zero(of:over:) holds`() {
            Self.record("Algebra.Law.Annihilation.zero(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Annihilation.zero(of: Self.integers, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Associativity.check(of:over:) holds`() {
            Self.record("Algebra.Law.Associativity.check(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Associativity.check(of: Self.semigroup, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Commutativity.check(of:over:) holds`() {
            Self.record("Algebra.Law.Commutativity.check(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Commutativity.check(of: { $0 &+ $1 }, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Compatibility.scalar(of:over:_:) holds`() {
            Self.record("Algebra.Law.Compatibility.scalar(of:over:_:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Compatibility.scalar(of: Self.module, over: Self.elements, Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Distributivity.left(of:over:) holds`() {
            Self.record("Algebra.Law.Distributivity.left(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Distributivity.left(of: Self.integers, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Distributivity.right(of:over:) holds`() {
            Self.record("Algebra.Law.Distributivity.right(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Distributivity.right(of: Self.integers, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Distributivity.scalar(of:over:_:) holds`() {
            Self.record("Algebra.Law.Distributivity.scalar(of:over:_:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Distributivity.scalar(of: Self.module, over: Self.elements, Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Distributivity.addition(of:over:_:) holds`() {
            Self.record("Algebra.Law.Distributivity.addition(of:over:_:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Distributivity.addition(of: Self.module, over: Self.elements, Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Identity.left(of:over:) holds`() {
            Self.record("Algebra.Law.Identity.left(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Identity.left(of: Self.additive, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Identity.right(of:over:) holds`() {
            Self.record("Algebra.Law.Identity.right(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Identity.right(of: Self.additive, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Inverse.left(of:over:) holds`() {
            Self.record("Algebra.Law.Inverse.left(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Inverse.left(of: Self.group, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Inverse.right(of:over:) holds`() {
            Self.record("Algebra.Law.Inverse.right(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Inverse.right(of: Self.group, over: Self.elements))
            }
        }

        @Test
        func `Algebra.Law.Reciprocal.check(of:over:) holds`() {
            Self.record("Algebra.Law.Reciprocal.check(of:over:)", expected: 0) {
                Benchmark.consume(Algebra.Law.Reciprocal.check(of: Self.field, over: Self.reals))
            }
        }
    }
#endif
