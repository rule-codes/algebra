#if Modular
    import Algebra
    import Algebra_Modular
    import Algebra_Test_Support
    import Cardinal
    import Ordinal
    import Testing

    @Suite
    struct `Algebra.Law.Residual Tests` {
        enum Seven: Algebra.Residual {
            static var capacity: Cardinal { Cardinal(7) }
        }

        @Test
        func `a residue type admits the ordinals below its capacity and no other`() {
            let samples = [0, 6, 7, UInt.max].map(Ordinal.init)
            #expect(Algebra.Law.Residual.check(Seven.self, over: samples) == nil)
        }
    }
#endif
