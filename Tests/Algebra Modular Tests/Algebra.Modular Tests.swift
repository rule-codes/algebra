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

        typealias Large = Tagged<Capacity<62>, Ordinal>
        typealias Edge = Tagged<Capacity<32>, Ordinal>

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
        func `One is one reduced modulo n, so in Z of one it equals zero`() {
            #expect(Algebra.Z<1>.one == Algebra.Z<1>.zero)
            #expect(Algebra.Z<5>.one.underlying.rawValue == 1)
        }

        @Test
        func `Multiplying fails when the raw product overflows, even when the reduced result would fit`() throws {
            let large = try Large(Ordinal(UInt(1) << 32))
            #expect(throws: Algebra.Modular.Error.arithmetic) { try large * large }
        }

        @Test
        func `A ring exists only while the square of the largest residue fits`() throws {
            #expect(Edge.ring != nil)
            #expect(Tagged<Successor<32>, Ordinal>.ring == nil)
            #expect(Large.ring == nil)
            #expect(Large.semiring == nil)
        }

        @Test
        func `Inside the ring, multiplication never fails`() throws {
            let ring = try #require(Edge.ring)
            let largest = try Edge(Ordinal(UInt(4_294_967_295)))
            #expect(ring.multiplying(largest, largest) == (try largest * largest))
            #expect(ring.multiplying(largest, largest).underlying.rawValue == 1)
        }

        @Test
        func `A field exists only for a prime modulus with a ring`() {
            #expect(Algebra.Z<1>.field() == nil)
            #expect(Algebra.Z<6>.field() == nil)
            #expect(Algebra.Z<7>.field() != nil)
            #expect(Tagged<Prime, Ordinal>.field() == nil)
        }

        @Test
        func `The field's reciprocal of zero fails and every other reciprocal multiplies to one`() throws {
            let field = try #require(Algebra.Z<7>.field())
            #expect(throws: Algebra.Field<Algebra.Z<7>>.Error.nonInvertible) { try field.reciprocal(.zero) }
            for raw in UInt(1)..<7 {
                let element = try Algebra.Z<7>(Ordinal(raw))
                #expect(field.multiplying(element, try field.reciprocal(element)) == field.one)
            }
        }
    }
#endif
