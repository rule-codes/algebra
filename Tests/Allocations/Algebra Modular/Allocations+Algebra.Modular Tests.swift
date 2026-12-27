#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra_Modular
    import Benchmark
    import Testing

    extension Allocations {
        static let ordinal: Ordinal = Ordinal(UInt(3))
        static let three: Algebra.Z<5>? = Self.residue(Self.ordinal)
        static let four: Algebra.Z<5>? = Self.residue(Ordinal(UInt(4)))

        static func residue(_ ordinal: Ordinal) -> Algebra.Z<5>? {
            do { return try Algebra.Z<5>(ordinal) } catch { return nil }
        }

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
                do { Benchmark.consume(try Algebra.Z<5>.zero) } catch {}
            }
        }

        @Test
        func `Algebra.Modular.Element.one reduces one`() {
            Self.record("Algebra.Modular.Element.one", expected: 0) {
                do { Benchmark.consume(try Algebra.Z<5>.one) } catch {}
            }
        }

        @Test
        func `Algebra.Modular.Element.negated negates its residue`() {
            guard let three = Self.three else { return }
            Self.record("Algebra.Modular.Element.negated", expected: 0) {
                Benchmark.consume(three.negated)
            }
        }

        @Test
        func `Algebra.Modular.Element.<(_:_:) compares two residues`() {
            guard let three = Self.three, let four = Self.four else { return }
            Self.record("Algebra.Modular.Element.<(_:_:)", expected: 0) {
                Benchmark.consume(three < four)
            }
        }

        @Test
        func `Algebra.Modular.Element.+(_:_:) adds two residues`() {
            guard let three = Self.three, let four = Self.four else { return }
            Self.record("Algebra.Modular.Element.+(_:_:)", expected: 0) {
                Benchmark.consume(three + four)
            }
        }

        @Test
        func `Algebra.Modular.Element.+=(_:_:) adds in place`() {
            guard let three = Self.three, let four = Self.four else { return }
            Self.record("Algebra.Modular.Element.+=(_:_:)", expected: 0) {
                var value = three
                value += four
                Benchmark.consume(value)
            }
        }

        @Test
        func `Algebra.Modular.Element.-(_:_:) subtracts two residues`() {
            guard let three = Self.three, let four = Self.four else { return }
            Self.record("Algebra.Modular.Element.-(_:_:)", expected: 0) {
                Benchmark.consume(three - four)
            }
        }

        @Test
        func `Algebra.Modular.Element.-=(_:_:) subtracts in place`() {
            guard let three = Self.three, let four = Self.four else { return }
            Self.record("Algebra.Modular.Element.-=(_:_:)", expected: 0) {
                var value = three
                value -= four
                Benchmark.consume(value)
            }
        }

        @Test
        func `Algebra.Modular.Element.prefix -(_:) negates a residue`() {
            guard let three = Self.three else { return }
            Self.record("Algebra.Modular.Element.prefix -(_:)", expected: 0) {
                Benchmark.consume(-three)
            }
        }

        @Test
        func `Algebra.Modular.Element.*(_:_:) multiplies two residues`() {
            guard let three = Self.three, let four = Self.four else { return }
            Self.record("Algebra.Modular.Element.*(_:_:)", expected: 0) {
                Benchmark.consume(three * four)
            }
        }

        @Test
        func `Algebra.Modular.Element.*=(_:_:) multiplies in place`() {
            guard let three = Self.three, let four = Self.four else { return }
            Self.record("Algebra.Modular.Element.*=(_:_:)", expected: 0) {
                var value = three
                value *= four
                Benchmark.consume(value)
            }
        }

        @Test
        func `Algebra.Modular.Element.ring keeps its operations in closures`() {
            Self.record("Algebra.Modular.Element.ring", expected: 0) {
                do { Benchmark.consume(try Algebra.Z<5>.ring) } catch {}
            }
        }

        @Test
        func `Algebra.Modular.Element.semiring keeps its operations in closures`() {
            Self.record("Algebra.Modular.Element.semiring", expected: 0) {
                do { Benchmark.consume(try Algebra.Z<5>.semiring) } catch {}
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
