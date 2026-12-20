#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra_Modular
    import Benchmark
    import Testing

    extension Allocations {
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let ordinal: Ordinal = Ordinal(UInt(3))
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let three: Algebra.Z<5> = Algebra.Z<5>.one + Algebra.Z<5>.one + Algebra.Z<5>.one
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let four: Algebra.Z<5> = Self.three + Algebra.Z<5>.one

        @Test
        func `Algebra.Residue.capacity reads its modulus`() {
            Self.record("Algebra.Residue.capacity", expected: 0) {
                Benchmark.consume(Algebra.Residue<5>.capacity)
            }
        }

        @Test
        func `Tagged.init(_:) checks its residue`() {
            Self.record("Tagged.init(_:)", expected: 0) {
                do { Benchmark.consume(try Algebra.Z<5>(Self.ordinal)) } catch {}
            }
        }

        @Test
        func `Tagged.zero reduces zero`() {
            Self.record("Tagged.zero", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.zero)
            }
        }

        @Test
        func `Tagged.one reduces one`() {
            Self.record("Tagged.one", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.one)
            }
        }

        @Test
        func `Tagged.negated negates its residue`() {
            Self.record("Tagged.negated", expected: 0) {
                Benchmark.consume(Self.three.negated)
            }
        }

        @Test
        func `Tagged.+(_:_:) adds two residues`() {
            Self.record("Tagged.+(_:_:)", expected: 0) {
                Benchmark.consume(Self.three + Self.four)
            }
        }

        @Test
        func `Tagged.+=(_:_:) adds in place`() {
            Self.record("Tagged.+=(_:_:)", expected: 0) {
                var value = Self.three
                value += Self.four
                Benchmark.consume(value)
            }
        }

        @Test
        func `Tagged.-(_:_:) subtracts two residues`() {
            Self.record("Tagged.-(_:_:)", expected: 0) {
                Benchmark.consume(Self.three - Self.four)
            }
        }

        @Test
        func `Tagged.-=(_:_:) subtracts in place`() {
            Self.record("Tagged.-=(_:_:)", expected: 0) {
                var value = Self.three
                value -= Self.four
                Benchmark.consume(value)
            }
        }

        @Test
        func `Tagged.prefix -(_:) negates a residue`() {
            Self.record("Tagged.prefix -(_:)", expected: 0) {
                Benchmark.consume(-Self.three)
            }
        }

        @Test
        func `Tagged.*(_:_:) multiplies two residues`() {
            Self.record("Tagged.*(_:_:)", expected: 0) {
                do { Benchmark.consume(try Self.three * Self.four) } catch {}
            }
        }

        @Test
        func `Tagged.*=(_:_:) multiplies in place`() {
            Self.record("Tagged.*=(_:_:)", expected: 0) {
                var value = Self.three
                do { try value *= Self.four } catch {}
                Benchmark.consume(value)
            }
        }

        @Test
        func `Tagged.ring keeps its operations in closures`() {
            Self.record("Tagged.ring", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.ring)
            }
        }

        @Test
        func `Tagged.semiring keeps its operations in closures`() {
            Self.record("Tagged.semiring", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.semiring)
            }
        }

        @Test
        func `Tagged.field() keeps its operations in closures`() {
            Self.record("Tagged.field()", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.field())
            }
        }
    }
#endif
