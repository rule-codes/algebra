#if Syntax
    import Algebra_Test_Support
    import Algebra_Monoid_Macro
    import Testing

    @Monoid private struct Totals: Equatable {
        let count: Int
        let label: String
    }
    @Monoid private struct Unit: Equatable {}
    @Test func `product monoid inherits its chosen component laws`() {
        let integers = Algebra.Monoid<Int>(identity: 0, combining: +)
        let strings = Algebra.Monoid<String>(identity: "", combining: +)
        let monoid = Totals.monoid(count: integers, label: strings)
        let samples = [-1, 0, 1].flatMap { n in ["", "a", "b"].map { Totals(count: n, label: $0) } }
        #expect(Algebra.Law.Associativity.check(of: monoid.semigroup, over: samples) == nil)
        #expect(
            Algebra.Law.Equation.check(
                "left unit",
                over: samples,
                lhs: { monoid.combining(monoid.identity, $0) },
                rhs: { $0 }
            ) == nil
        )
        #expect(
            Algebra.Law.Equation.check(
                "right unit",
                over: samples,
                lhs: { monoid.combining($0, monoid.identity) },
                rhs: { $0 }
            ) == nil
        )
        #expect(Unit.monoid().combining(Unit(), Unit()) == Unit())
    }
    @Test func `numeric choice is explicit and transport preserves it`() {
        let addition = Algebra.Monoid<Int>(identity: 0, combining: +)
        let multiplication = Algebra.Monoid<Int>(identity: 1, combining: *)
        #expect(addition.combining(2, 3) == 5)
        #expect(multiplication.combining(2, 3) == 6)
        struct Wrapped: Equatable { let value: Int }
        let transported = addition.transported(to: Wrapped.init, from: { $0.value })
        #expect(
            Algebra.Law.Equation.check(
                "transport operation",
                over: [-2, 0, 3],
                lhs: { transported.combining(Wrapped(value: $0), Wrapped(value: 1)).value },
                rhs: { addition.combining($0, 1) }
            ) == nil
        )
    }
#endif

#if Syntax
    @Monoid private struct Pair: Equatable {
        let left: Int
        let right: Int
    }

    @Test func `The derived identity and combination are each field's own`() {
        let addition = Algebra.Monoid<Int>(identity: 0, combining: +)
        let multiplication = Algebra.Monoid<Int>(identity: 1, combining: *)
        let monoid = Pair.monoid(left: addition, right: multiplication)
        #expect(monoid.identity == Pair(left: 0, right: 1))
        #expect(monoid.combining(Pair(left: 2, right: 3), Pair(left: 4, right: 5)) == Pair(left: 6, right: 15))
    }

    @Test func `The product monoid fails a law when a component monoid fails it`() {
        let addition = Algebra.Monoid<Int>(identity: 0, combining: +)
        let subtraction = Algebra.Monoid<Int>(identity: 0, combining: -)
        let monoid = Pair.monoid(left: addition, right: subtraction)
        let samples = [0, 1, 2].map { Pair(left: $0, right: $0) }
        #expect(Algebra.Law.Associativity.check(of: monoid.semigroup, over: samples) != nil)
    }
#endif
