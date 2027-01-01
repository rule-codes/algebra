#if Modular
    import Algebra_Modular
    import Testing

    @Suite struct `Algebra.Z Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }

    extension `Algebra.Z Tests`.Unit {

        @Test
        func `runtime modular arithmetic wraps at the modulus`() throws {
            let modulus = try Algebra.Modular.Modulus(Cardinal(7))

            #expect(
                Algebra.Modular.add(Ordinal(UInt(5)), Ordinal(UInt(4)), modulus: modulus).rawValue
                    == 2
            )
            #expect(
                Algebra.Modular.subtract(Ordinal(UInt(1)), Ordinal(UInt(3)), modulus: modulus)
                    .rawValue == 5
            )
            #expect(Algebra.Modular.negate(Ordinal(UInt(2)), modulus: modulus).rawValue == 5)
        }

        @Test
        func `runtime successor and predecessor wrap`() throws {
            let modulus = try Algebra.Modular.Modulus(Cardinal(7))

            #expect(Algebra.Modular.successor(Ordinal(UInt(6)), modulus: modulus).rawValue == 0)
            #expect(Algebra.Modular.predecessor(Ordinal.zero, modulus: modulus).rawValue == 6)
        }

        @Test
        func `typed residue arithmetic stays in its class`() throws {
            let a = try Algebra.Z<5>(Ordinal(UInt(3)))
            let b = try Algebra.Z<5>(Ordinal(UInt(4)))

            #expect((a + b).underlying.rawValue == 2)
            #expect((a - b).underlying.rawValue == 4)
            #expect((-a).underlying.rawValue == 2)
            #expect((a * b).underlying.rawValue == 2)
        }
    }

    extension `Algebra.Z Tests`.`Edge Case` {

        @Test
        func `zero modulus is rejected`() {
            #expect(throws: Algebra.Modular.Modulus.Error.zero) {
                try Algebra.Modular.Modulus(Cardinal.zero)
            }
        }

        @Test
        func `typed residue rejects its upper bound`() {
            let bound = Ordinal(UInt(5))

            #expect(throws: Algebra.Modular.Error.bounds(bound)) {
                try Algebra.Z<5>(bound)
            }
        }
    }

    extension `Algebra.Z Tests`.Integration {

        @Test
        func `ring witnesses use modular identities`() throws {
            let ring = try Algebra.Z<6>.ring
            let value = try Algebra.Z<6>(Ordinal(UInt(4)))

            #expect(ring.ring.additive.combining(value, ring.ring.additive.identity).underlying.rawValue == 4)
            #expect(
                ring.ring.multiplicative.combining(value, ring.ring.multiplicative.identity)
                    .underlying.rawValue == 4
            )
        }

        @Test
        func `prime modulus exposes reciprocal witness`() throws {
            let field = try #require(Algebra.Z<5>.field())
            let value = try Algebra.Z<5>(Ordinal(UInt(4)))
            let reciprocal = try field.reciprocal(value)

            #expect(reciprocal.underlying.rawValue == 4)
            #expect(
                field.multiplicative.combining(value, reciprocal).underlying.rawValue
                    == field.one.underlying.rawValue
            )
        }
    }

    extension `Algebra.Z Tests`.`Edge Case` {

        private func expectNoZero<Residue: Algebra.Residual>(_: Algebra.Modular.Element<Residue>.Type) {
            #expect(throws: Algebra.Modular.Error.bounds(.zero)) { try Algebra.Modular.Element<Residue>.zero }
        }

        @Test
        func `a class modulo zero or less holds no residue, so each element asked of it is an error`() {
            #expect(Algebra.Residue<0>.capacity == Cardinal.zero)
            // swift-format-ignore
            #expect(Algebra.Residue< -3>.capacity == Cardinal.zero)
            #expect(throws: Algebra.Modular.Error.bounds(.zero)) { try Algebra.Z<0>.zero }
            #expect(throws: Algebra.Modular.Error.bounds(Ordinal(UInt(1)))) { try Algebra.Z<0>.one }
            // swift-format-ignore
            expectNoZero(Algebra.Z< -3>.self)
            #expect(throws: Algebra.Modular.Error.bounds(.zero)) { try Algebra.Z<0>.ring }
            #expect(throws: Algebra.Modular.Error.bounds(.zero)) { try Algebra.Z<0>.semiring }
            #expect(Algebra.Z<0>.field() == nil)
        }
    }

    extension `Algebra.Z Tests`.Unit {
        @Test
        func `moduli are ordered by their cardinal`() throws {
            let five = try Algebra.Modular.Modulus(Cardinal(5))
            let seven = try Algebra.Modular.Modulus(Cardinal(7))
            #expect(five < seven)
            #expect(!(seven < five))
        }

        @Test
        func `compound assignment wraps as the operator it names does`() throws {
            var value = try Algebra.Z<5>(Ordinal(UInt(3)))
            let four = try Algebra.Z<5>(Ordinal(UInt(4)))
            value += four
            #expect(value.underlying.rawValue == 2)
            value -= four
            #expect(value.underlying.rawValue == 3)
            value *= four
            #expect(value.underlying.rawValue == 2)
        }

        @Test
        func `the residue ring multiplies modulo n and negates additively`() throws {
            let ring = try Algebra.Z<5>.ring
            let three = try Algebra.Z<5>(Ordinal(UInt(3)))
            let four = try Algebra.Z<5>(Ordinal(UInt(4)))
            #expect(ring.multiplying(three, four).underlying.rawValue == 2)
            #expect(ring.adding(three, ring.negating(three)) == ring.zero)
        }

        @Test
        func `a residue class holds as many residues as its modulus`() {
            #expect(Algebra.Residue<7>.capacity == Cardinal(7))
        }
    }
#endif
