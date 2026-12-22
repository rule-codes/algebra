#if Syntax
    import Algebra_Monoid_Macro
    import Testing

    @Monoid private struct Sides: Equatable {
        let lhs: Int
        let rhs: Int
    }

    @Monoid private struct Unwrapped {
        var value: Int!
    }

    @Monoid private struct Keyword: Equatable {
        var `default`: Int
    }

    @Test func `A monoid derives for fields named as the operands of combining are`() {
        let sum = Algebra.Monoid<Int>(identity: 0, combining: +)
        let monoid = Sides.monoid(lhs: sum, rhs: sum)
        #expect(monoid.combining(Sides(lhs: 1, rhs: 2), Sides(lhs: 3, rhs: 4)) == Sides(lhs: 4, rhs: 6))
    }

    @Test func `A monoid derives for an implicitly unwrapped field`() {
        let first = Algebra.Monoid<Int?>(identity: nil, combining: { $0 ?? $1 })
        let monoid = Unwrapped.monoid(value: first)
        #expect(monoid.combining(monoid.identity, Unwrapped(value: 2)).value == 2)
    }

    @Test func `A monoid derives for a field named by a keyword`() {
        let sum = Algebra.Monoid<Int>(identity: 0, combining: +)
        let monoid = Keyword.monoid(default: sum)
        #expect(monoid.combining(Keyword(default: 1), Keyword(default: 2)) == Keyword(default: 3))
    }
#endif
