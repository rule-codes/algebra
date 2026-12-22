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
        func `Algebra.Modular.Element.init(_:) checks its residue`() {
            Self.record("Algebra.Modular.Element.init(_:)", expected: 0) {
                do { Benchmark.consume(try Algebra.Z<5>(Self.ordinal)) } catch {}
            }
        }

        @Test
        func `Algebra.Modular.Element.zero reduces zero`() {
            Self.record("Algebra.Modular.Element.zero", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.zero)
            }
        }

        @Test
        func `Algebra.Modular.Element.one reduces one`() {
            Self.record("Algebra.Modular.Element.one", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.one)
            }
        }

        @Test
        func `Algebra.Modular.Element.negated negates its residue`() {
            Self.record("Algebra.Modular.Element.negated", expected: 0) {
                Benchmark.consume(Self.three.negated)
            }
        }

        @Test
        func `Algebra.Modular.Element.<(_:_:) compares two residues`() {
            Self.record("Algebra.Modular.Element.<(_:_:)", expected: 0) {
                Benchmark.consume(Self.three < Self.four)
            }
        }

        @Test
        func `Algebra.Modular.Element.+(_:_:) adds two residues`() {
            Self.record("Algebra.Modular.Element.+(_:_:)", expected: 0) {
                Benchmark.consume(Self.three + Self.four)
            }
        }

        @Test
        func `Algebra.Modular.Element.+=(_:_:) adds in place`() {
            Self.record("Algebra.Modular.Element.+=(_:_:)", expected: 0) {
                var value = Self.three
                value += Self.four
                Benchmark.consume(value)
            }
        }

        @Test
        func `Algebra.Modular.Element.-(_:_:) subtracts two residues`() {
            Self.record("Algebra.Modular.Element.-(_:_:)", expected: 0) {
                Benchmark.consume(Self.three - Self.four)
            }
        }

        @Test
        func `Algebra.Modular.Element.-=(_:_:) subtracts in place`() {
            Self.record("Algebra.Modular.Element.-=(_:_:)", expected: 0) {
                var value = Self.three
                value -= Self.four
                Benchmark.consume(value)
            }
        }

        @Test
        func `Algebra.Modular.Element.prefix -(_:) negates a residue`() {
            Self.record("Algebra.Modular.Element.prefix -(_:)", expected: 0) {
                Benchmark.consume(-Self.three)
            }
        }

        @Test
        func `Algebra.Modular.Element.*(_:_:) multiplies two residues`() {
            Self.record("Algebra.Modular.Element.*(_:_:)", expected: 0) {
                Benchmark.consume(Self.three * Self.four)
            }
        }

        @Test
        func `Algebra.Modular.Element.*=(_:_:) multiplies in place`() {
            Self.record("Algebra.Modular.Element.*=(_:_:)", expected: 0) {
                var value = Self.three
                value *= Self.four
                Benchmark.consume(value)
            }
        }

        @Test
        func `Algebra.Modular.Element.ring keeps its operations in closures`() {
            Self.record("Algebra.Modular.Element.ring", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.ring)
            }
        }

        @Test
        func `Algebra.Modular.Element.semiring keeps its operations in closures`() {
            Self.record("Algebra.Modular.Element.semiring", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.semiring)
            }
        }

        @Test
        func `Algebra.Modular.Element.field() keeps its operations in closures`() {
            Self.record("Algebra.Modular.Element.field()", expected: 0) {
                Benchmark.consume(Algebra.Z<5>.field())
            }
        }
    }
#endif
