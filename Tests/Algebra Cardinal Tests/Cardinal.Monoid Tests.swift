#if Cardinal
    import Cardinal
    import Algebra
    import Algebra_Cardinal
    import Testing

    extension Cardinal {
        @Suite struct Monoid {
            @Suite struct Unit {}
        }
    }

    extension Cardinal.Monoid.Unit {
        @Test
        func `identity is zero`() {
            let monoid = Cardinal.monoid
            #expect(monoid.identity == Cardinal(UInt(0)))
        }

        @Test
        func `combining matches addition`() {
            let monoid = Cardinal.monoid
            let a = Cardinal(UInt(3))
            let b = Cardinal(UInt(5))
            #expect(monoid.combining(a, b) == Cardinal(UInt(8)))
        }

        @Test
        func `identity left`() {
            let monoid = Cardinal.monoid
            let a = Cardinal(UInt(7))
            #expect(monoid.combining(monoid.identity, a) == a)
        }

        @Test
        func `identity right`() {
            let monoid = Cardinal.monoid
            let a = Cardinal(UInt(7))
            #expect(monoid.combining(a, monoid.identity) == a)
        }

        @Test
        func `commutativity`() {
            let monoid = Cardinal.monoid
            let a = Cardinal(UInt(3))
            let b = Cardinal(UInt(5))
            #expect(monoid.combining(a, b) == monoid.combining(b, a))
        }

        @Test
        func `a sum past the greatest count is the greatest count, however the terms are grouped`() {
            let monoid = Cardinal.monoid
            let (large, one) = (Cardinal(UInt.max - 1), Cardinal.one)
            #expect(monoid.combining(large, one) == .max)
            #expect(monoid.combining(.max, one) == .max)
            #expect(monoid.combining(monoid.combining(large, one), one) == monoid.combining(large, monoid.combining(one, one)))
        }
    }
#endif
