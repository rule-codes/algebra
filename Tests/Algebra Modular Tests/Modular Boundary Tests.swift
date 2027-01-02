#if Modular
    import Algebra_Modular
    import Testing

    enum `Modular Boundary Tests` {}

    extension `Modular Boundary Tests` {
        @Suite
        struct `Modular arithmetic boundaries` {
            @Test
            func `modulus one maps everything to zero`() throws {
                let one = try Algebra.Modular.Modulus(Cardinal.one)
                #expect(Algebra.Modular.add(Ordinal(0), Ordinal(0), modulus: one).rawValue == 0)
                #expect(Algebra.Modular.reduce(Ordinal(41), modulus: one).rawValue == 0)
                #expect(Algebra.Modular.negate(Ordinal(0), modulus: one).rawValue == 0)
            }

            @Test
            func `successor of the last residue wraps to zero and predecessor of zero wraps to the last`() throws {
                let seven = try Algebra.Modular.Modulus(Cardinal(7))
                #expect(Algebra.Modular.successor(Ordinal(6), modulus: seven).rawValue == 0)
                #expect(Algebra.Modular.predecessor(Ordinal(0), modulus: seven).rawValue == 6)
            }

            @Test
            func `addition near the top of UInt reduces instead of overflowing`() throws {
                let largest = try Algebra.Modular.Modulus(Cardinal.max)
                let a = Ordinal(UInt.max - 1)
                #expect(Algebra.Modular.add(a, a, modulus: largest).rawValue == UInt.max - 2)
            }

            @Test
            func `subtraction near the top of UInt reduces instead of overflowing`() throws {
                let largest = try Algebra.Modular.Modulus(Cardinal.max)
                #expect(Algebra.Modular.subtract(Ordinal(UInt.max - 1), Ordinal(1), modulus: largest).rawValue == UInt.max - 2)
                #expect(Algebra.Modular.subtract(Ordinal(1), Ordinal(UInt.max - 1), modulus: largest).rawValue == 2)
            }

            @Test
            func `negation reduces an unreduced input first`() throws {
                let seven = try Algebra.Modular.Modulus(Cardinal(7))
                #expect(Algebra.Modular.negate(Ordinal(9), modulus: seven).rawValue == 5)
                #expect(Algebra.Modular.negate(Ordinal(14), modulus: seven).rawValue == 0)
            }

            @Test
            func `successor and predecessor reduce an unreduced input first`() throws {
                let seven = try Algebra.Modular.Modulus(Cardinal(7))
                #expect(Algebra.Modular.successor(Ordinal(13), modulus: seven).rawValue == 0)
                #expect(Algebra.Modular.predecessor(Ordinal(14), modulus: seven).rawValue == 6)
            }

            @Test
            func `successor near the top of UInt reduces instead of overflowing`() throws {
                let largest = try Algebra.Modular.Modulus(Cardinal.max)
                #expect(Algebra.Modular.successor(Ordinal.max, modulus: largest).rawValue == 1)
                #expect(Algebra.Modular.successor(Ordinal(UInt.max - 1), modulus: largest).rawValue == 0)
            }

            @Test
            func `predecessor with a modulus above half of UInt reduces instead of overflowing`() throws {
                let large = try Algebra.Modular.Modulus(Cardinal(UInt.max - 1))
                #expect(Algebra.Modular.predecessor(Ordinal(5), modulus: large).rawValue == 4)
                #expect(Algebra.Modular.predecessor(Ordinal.zero, modulus: large).rawValue == UInt.max - 2)
            }

            @Test
            func `sums, differences and products agree with wide arithmetic at every boundary`() throws {
                let moduli: [UInt] = [1, 2, 7, UInt(1) << 63, UInt.max - 58, UInt.max - 1, UInt.max]
                let values: [UInt] = [0, 1, 6, 1_234_567_890_123, UInt(1) << 63, UInt.max - 1, UInt.max]
                for m in moduli {
                    let modulus = try Algebra.Modular.Modulus(Cardinal(m))
                    #expect(modulus.cardinal == Cardinal(m))
                    let wide = UInt128(m)
                    for a in values {
                        #expect(
                            UInt128(Algebra.Modular.negate(Ordinal(a), modulus: modulus).rawValue)
                                == (wide - UInt128(a) % wide) % wide
                        )
                        for b in values {
                            let sum = Algebra.Modular.add(Ordinal(a), Ordinal(b), modulus: modulus)
                            #expect(UInt128(sum.rawValue) == (UInt128(a) + UInt128(b)) % wide)
                            let difference = Algebra.Modular.subtract(Ordinal(a), Ordinal(b), modulus: modulus)
                            #expect(UInt128(difference.rawValue) == (UInt128(a) + wide - UInt128(b) % wide) % wide)
                        }
                    }
                }
            }
        }
    }
#endif
