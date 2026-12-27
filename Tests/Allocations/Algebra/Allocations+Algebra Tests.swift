#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra
    import Benchmark
    import Testing

    extension Allocations {
        static let element: Swift.Int = 1
        static var semilattice: Algebra.Semilattice<Swift.Int> {
            .init(identity: 0, combining: { $0 | $1 })
        }
        static var boolean: Algebra.Boolean<Swift.Int> {
            .init(lattice: .init(join: Self.semilattice, meet: Self.semilattice), complementing: { ~$0 })
        }
        static var monoid: Algebra.Monoid<Swift.Int> {
            .init(identity: 0, combining: { $0 &+ $1 })
        }

        @Test
        func `Algebra.Boolean.ring keeps its operations in closures`() {
            // CEILING: The additive group combines by the exclusive or, a closure that captures the lattice.
            Self.record("Algebra.Boolean.ring", expected: 1) {
                Benchmark.consume(Self.boolean.ring)
            }
        }

        @Test
        func `Algebra.Monoid.transported(to:from:) keeps both maps in a closure`() {
            // CEILING: The new combining closure captures the monoid and both maps, one heap box.
            Self.record("Algebra.Monoid.transported(to:from:)", expected: 1) {
                Benchmark.consume(Self.monoid.transported(to: { $0 &* 2 }, from: { $0 / 2 }))
            }
        }
    }
#endif
