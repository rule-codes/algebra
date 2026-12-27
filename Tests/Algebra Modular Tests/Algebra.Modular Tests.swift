#if Modular
    import Algebra_Modular
    import Testing

    enum `Algebra.Modular Tests` {}

    extension `Algebra.Modular Tests` {
        @Suite struct `Residues stay in their class` {}
    }

    extension `Algebra.Modular Tests`.`Residues stay in their class` {

        enum Capacity<let bits: Int>: Algebra.Residual {
            static var capacity: Cardinal { Cardinal(UInt(1) << UInt(bits)) }
        }

        enum Successor<let bits: Int>: Algebra.Residual {
            static var capacity: Cardinal { Cardinal((UInt(1) << UInt(bits)) + 1) }
        }

        enum Prime: Algebra.Residual {
            static var capacity: Cardinal { Cardinal(UInt(4_294_967_311)) }
        }

        enum Mersenne: Algebra.Residual {
            static var capacity: Cardinal { Cardinal(UInt(2_305_843_009_213_693_951)) }
        }

        enum Largest: Algebra.Residual {
            static var capacity: Cardinal { Cardinal(UInt.max - 58) }
        }

        enum Carmichael: Algebra.Residual {
            static var capacity: Cardinal { Cardinal(UInt(561)) }
        }

        enum Pseudoprime: Algebra.Residual {
            static var capacity: Cardinal { Cardinal(UInt(3_215_031_751)) }
        }

        @Test
        func `Adding, subtracting and reducing accept any ordinal and reduce it first`() throws {
            let seven = try Algebra.Modular.Modulus(Cardinal(7))
            let top = Ordinal(UInt.max)
            let residue = UInt.max % 7
            #expect(Algebra.Modular.add(top, top, modulus: seven).rawValue == (residue * 2) % 7)
            #expect(Algebra.Modular.subtract(Ordinal(UInt(3)), top, modulus: seven).rawValue == (3 + 7 - residue) % 7)
            #expect(Algebra.Modular.reduce(top, modulus: seven).rawValue == residue)
        }

        @Test
        func `Under modulus one, successor and predecessor are zero`() throws {
            let one = try Algebra.Modular.Modulus(Cardinal.one)
            #expect(Algebra.Modular.successor(Ordinal(UInt(5)), modulus: one).rawValue == 0)
            #expect(Algebra.Modular.predecessor(Ordinal.zero, modulus: one).rawValue == 0)
        }

        @Test
        func `Residues are ordered as their representatives and form a semiring`() throws {
            let two = try Algebra.Z<7>(Ordinal(UInt(2)))
            let five = try Algebra.Z<7>(Ordinal(UInt(5)))
            #expect(two < five)
            #expect(!(five < two))
            let semiring = try Algebra.Z<7>.semiring.semiring
            #expect(semiring.multiplicative.combining(semiring.additive.combining(two, five), five) == (try .zero))
        }

        @Test
        func `One is one reduced modulo n, so in Z of one it equals zero`() throws {
            #expect(try Algebra.Z<1>.one == Algebra.Z<1>.zero)
            #expect(try Algebra.Z<5>.one.underlying.rawValue == 1)
        }

        @Test
        func `Multiplying reduces the full-width product, so a large modulus never fails`() throws {
            typealias Residue = Algebra.Modular.Element<Mersenne>
            let one = try Residue.one
            let minusOne = -one
            #expect(minusOne * minusOne == one)
            let large = try Algebra.Modular.Element<Capacity<62>>(Ordinal(UInt(1) << 32))
            #expect(try large * large == .zero)
        }

        @Test
        func `Every capacity has a ring that multiplies as the operator does`() throws {
            typealias Residue = Algebra.Modular.Element<Successor<32>>
            let largest = try Residue(Ordinal(UInt(4_294_967_296)))
            #expect(try Residue.ring.multiplying(largest, largest) == largest * largest)
            #expect((largest * largest).underlying.rawValue == 1)
        }

        @Test
        func `A field exists only for a prime modulus, however large`() {
            #expect(Algebra.Z<1>.field() == nil)
            #expect(Algebra.Z<2>.field() != nil)
            #expect(Algebra.Z<6>.field() == nil)
            #expect(Algebra.Z<7>.field() != nil)
            #expect(Algebra.Z<1369>.field() == nil)
            #expect(Algebra.Modular.Element<Carmichael>.field() == nil)
            #expect(Algebra.Modular.Element<Pseudoprime>.field() == nil)
            #expect(Algebra.Modular.Element<Successor<32>>.field() == nil)
            #expect(Algebra.Modular.Element<Prime>.field() != nil)
            #expect(Algebra.Modular.Element<Mersenne>.field() != nil)
            #expect(Algebra.Modular.Element<Largest>.field() != nil)
        }

        @Test
        func `The reciprocal under a large prime multiplies to one`() throws {
            typealias Residue = Algebra.Modular.Element<Largest>
            let field = try #require(Residue.field())
            let element = try Residue(Ordinal(UInt(1_234_567_890_123)))
            #expect(try element * field.reciprocal(element) == .one)
        }

        @Test
        func `A residue takes no integer literal, so it cannot start outside its class`() {
            #expect(!(Algebra.Z<5>.self is any ExpressibleByIntegerLiteral.Type))
        }

        @Test
        func `The field's reciprocal of zero fails and every other reciprocal multiplies to one`() throws {
            let field = try #require(Algebra.Z<7>.field())
            #expect(throws: Algebra.Field<Algebra.Z<7>>.Error.nonInvertible) { try field.reciprocal(field.zero) }
            for raw in UInt(1)..<7 {
                let element = try Algebra.Z<7>(Ordinal(raw))
                #expect(field.multiplying(element, try field.reciprocal(element)) == field.one)
            }
        }
    }
#endif
