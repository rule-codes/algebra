import Algebra_Test_Support
import Synchronization
import Testing

enum `Algebra.Law.Check Tests` {}

extension `Algebra.Law.Check Tests` {
    @Suite struct `A law check walks its samples in order and reports the first violation` {}
}

extension `Algebra.Law.Check Tests`.`A law check walks its samples in order and reports the first violation` {

    final class Count: Sendable {
        private let tally = Mutex(0)

        var calls: Int { tally.withLock { $0 } }

        func record() { tally.withLock { $0 += 1 } }

        func reset() { tally.withLock { $0 = 0 } }
    }

    static func ring(multiplying: @escaping @Sendable (borrowing Int, borrowing Int) -> Int) -> Algebra.Ring<Int> {
        .init(
            additive: .init(group: .init(identity: 0, combining: { $0 &+ $1 }, inverting: { 0 &- $0 })),
            multiplicative: .init(identity: 1, combining: multiplying)
        )
    }

    static func module(count: Count) -> Algebra.Module<Int, Int> {
        .init(
            scalars: ring(multiplying: { $0 &* $1 }),
            vectors: .init(group: .init(identity: 0, combining: { $0 &+ $1 }, inverting: { 0 &- $0 })),
            scaling: { scalar, vector in
                count.record()
                return scalar &* vector
            }
        )
    }

    @Test
    func `No initializer verifies a claim of commutativity or idempotence`() {
        let subtraction = Algebra.Monoid<Int>(identity: 0, combining: { $0 &- $1 })
        let monoid = Algebra.Monoid<Int>.Commutative(monoid: subtraction)
        let group = Algebra.Group<Int>.Abelian(
            group: .init(identity: 0, combining: { $0 &- $1 }, inverting: { $0 })
        )
        let semilattice = Algebra.Semilattice<Int>(identity: 0, combining: { $0 &+ $1 })
        let ring = Algebra.Ring<Int>.Commutative(ring: Self.ring(multiplying: { $0 &* 2 &+ $1 }))
        let semiring = Algebra.Semiring<Int>.Commutative(semiring: Self.ring(multiplying: { $0 &* 2 &+ $1 }).semiring)
        let samples = [0, 1, 2]

        #expect(Algebra.Law.Commutativity.check(of: monoid.combining, over: samples) != nil)
        #expect(Algebra.Law.Commutativity.check(of: group.combining, over: samples) != nil)
        #expect(semilattice.combining(1, 1) != 1)
        #expect(Algebra.Law.Commutativity.check(of: { ring.multiplying($0, $1) }, over: samples) != nil)
        #expect(Algebra.Law.Commutativity.check(of: { semiring.multiplying($0, $1) }, over: samples) != nil)
    }

    @Test
    func `A check returns nil when the law holds and stops at the first violation in sample order`() {
        let subtraction = Algebra.Semigroup<Int>(combining: { $0 &- $1 })
        let associativity = Algebra.Law.Associativity.check(of: subtraction, over: [0, 1, 2])
        #expect(associativity?.elements == [0, 0, 1])

        let commutativity = Algebra.Law.Commutativity.check(of: { $0 &- $1 }, over: [5, 3, 1])
        #expect(commutativity?.elements == [5, 3])

        #expect(Algebra.Law.Commutativity.check(of: { $0 &+ $1 }, over: [5, 3, 1]) == nil)
    }

    @Test
    func `Associativity and distributivity try every triple and commutativity every pair`() {
        let count = Count()
        let semigroup = Algebra.Semigroup<Int>(combining: { lhs, rhs in
            count.record()
            return lhs &+ rhs
        })
        #expect(Algebra.Law.Associativity.check(of: semigroup, over: [0, 1, 2]) == nil)
        #expect(count.calls == 4 * 27)

        count.reset()
        let ring = Self.ring(multiplying: { lhs, rhs in
            count.record()
            return lhs &* rhs
        })
        #expect(Algebra.Law.Distributivity.left(of: ring, over: [0, 1, 2]) == nil)
        #expect(count.calls == 3 * 27)

        count.reset()
        #expect(Algebra.Law.Distributivity.right(of: ring, over: [0, 1, 2]) == nil)
        #expect(count.calls == 3 * 27)

        count.reset()
        #expect(
            Algebra.Law.Commutativity.check(
                of: { lhs, rhs in
                    count.record()
                    return lhs &+ rhs
                },
                over: [0, 1, 2]
            ) == nil
        )
        #expect(count.calls == 2 * 9)
    }

    @Test
    func `The module laws cost scalars squared times vectors, or scalars times vectors squared`() {
        let count = Count()
        let module = Self.module(count: count)
        let scalars = [0, 1, 2]
        let vectors = [0, 1]

        #expect(Algebra.Law.Compatibility.scalar(of: module, over: scalars, vectors) == nil)
        #expect(count.calls == 3 * 9 * 2)

        count.reset()
        #expect(Algebra.Law.Distributivity.addition(of: module, over: scalars, vectors) == nil)
        #expect(count.calls == 3 * 9 * 2)

        count.reset()
        #expect(Algebra.Law.Distributivity.scalar(of: module, over: scalars, vectors) == nil)
        #expect(count.calls == 3 * 3 * 4)
    }

    @Test
    func `A violation holds the offending inputs except for the module laws, which hold both sides`() {
        let broken = Algebra.Module<Int, Int>(
            scalars: Self.ring(multiplying: { $0 &* $1 }),
            vectors: .init(group: .init(identity: 0, combining: { $0 &+ $1 }, inverting: { 0 &- $0 })),
            scaling: { scalar, vector in scalar &+ vector }
        )
        let laws = [
            Algebra.Law.Compatibility.scalar(of: broken, over: [2, 3], [1]),
            Algebra.Law.Distributivity.scalar(of: broken, over: [2, 3], [1]),
            Algebra.Law.Distributivity.addition(of: broken, over: [2, 3], [1]),
        ]
        for violation in laws {
            #expect(violation != nil)
            if let violation { #expect(violation.elements == [violation.lhs, violation.rhs]) }
        }

        let semigroup = Algebra.Semigroup<Int>(combining: { $0 &- $1 })
        let associativity = Algebra.Law.Associativity.check(of: semigroup, over: [3, 5, 7])
        #expect(associativity?.elements == [3, 3, 3])
    }

    @Test
    func `Annihilation checks zero times a before a times zero`() {
        let ring = Self.ring(multiplying: { lhs, rhs in lhs &+ rhs })
        let violation = Algebra.Law.Annihilation.zero(of: ring, over: [3])
        #expect(violation?.law == "annihilation-left")
    }

    @Test
    func `A reciprocal of zero is a violation and a throw for any other element is a violation`() {
        let additive = Algebra.Group<Int>.Abelian(
            group: .init(identity: 0, combining: { $0 &+ $1 }, inverting: { 0 &- $0 })
        )
        let multiplicative = Algebra.Monoid<Int>.Commutative(
            monoid: .init(identity: 1, combining: { $0 &* $1 })
        )
        let totalReciprocal = Algebra.Field<Int>(
            additive: additive,
            multiplicative: multiplicative,
            reciprocal: { element throws(Algebra.Field<Int>.Error) in element }
        )
        let zeroOnly = Algebra.Field<Int>(
            additive: additive,
            multiplicative: multiplicative,
            reciprocal: { _ throws(Algebra.Field<Int>.Error) in throw .nonInvertible }
        )
        let units = Algebra.Field<Int>(
            additive: additive,
            multiplicative: multiplicative,
            reciprocal: { element throws(Algebra.Field<Int>.Error) in
                guard element != 0 else { throw .nonInvertible }
                return element
            }
        )

        #expect(Algebra.Law.Reciprocal.check(of: totalReciprocal, over: [0])?.elements == [0])
        #expect(Algebra.Law.Reciprocal.check(of: zeroOnly, over: [0]) == nil)
        #expect(Algebra.Law.Reciprocal.check(of: zeroOnly, over: [1])?.elements == [1])
        #expect(Algebra.Law.Reciprocal.check(of: units, over: [0, 1, -1]) == nil)
        #expect(Algebra.Law.Reciprocal.check(of: units, over: [2])?.lhs == 4)
    }

    @Test
    func `An equation check compares two observations per sample and leaves its elements empty`() {
        let holds = Algebra.Law.Equation.check("double", over: [1, 2, 3], lhs: { $0 * 2 }, rhs: { $0 + $0 })
        #expect(holds == nil)

        let fails = Algebra.Law.Equation.check("square", over: [1, 2, 3], lhs: { $0 * $0 }, rhs: { $0 + $0 })
        #expect(fails?.law == "square")
        #expect(fails?.elements.isEmpty == true)
        #expect(fails?.lhs == 1)
        #expect(fails?.rhs == 2)
    }

    @Test
    func `A transported monoid is a monoid only when the conversions undo each other, and nothing checks it`() {
        let addition = Algebra.Monoid<Int>(identity: 0, combining: { $0 &+ $1 })
        let lossy = addition.transported(to: { $0 / 2 }, from: { $0 })
        #expect(Algebra.Law.Identity.left(of: lossy, over: [3]) != nil)
        let inverse = addition.transported(to: { $0 * 2 }, from: { $0 / 2 })
        #expect(Algebra.Law.Identity.left(of: inverse, over: [0, 2, 4]) == nil)
        #expect(Algebra.Law.Associativity.check(of: inverse.semigroup, over: [0, 2, 4]) == nil)
    }

    @Test
    func `a law that holds on the left alone is violated on the right`() {
        let right = Algebra.Monoid<Int>(identity: 0, combining: { $1 })
        #expect(Algebra.Law.Identity.left(of: right, over: [3]) == nil)
        #expect(Algebra.Law.Identity.right(of: right, over: [3])?.law == "identity-right")

        let group = Algebra.Group<Int>(identity: 0, combining: { $0 &+ 2 &* $1 }, inverting: { -2 &* $0 })
        #expect(Algebra.Law.Inverse.left(of: group, over: [3]) == nil)
        #expect(Algebra.Law.Inverse.right(of: group, over: [3])?.law == "inverse-right")

        let first = Self.ring(multiplying: { lhs, _ in lhs })
        #expect(Algebra.Law.Annihilation.zero(of: first, over: [3])?.law == "annihilation-right")

        let square = Self.ring(multiplying: { $0 &* $0 &* $1 })
        #expect(Algebra.Law.Distributivity.left(of: square, over: [1, 2]) == nil)
        #expect(Algebra.Law.Distributivity.right(of: square, over: [1, 2])?.law == "distributivity-right")
    }

    @Test
    func `a module whose one does not keep a vector violates the identity of its action`() {
        let doubling = Algebra.Module<Int, Int>(
            scalars: Self.ring(multiplying: { $0 &* $1 }),
            vectors: .init(group: .init(identity: 0, combining: { $0 &+ $1 }, inverting: { 0 &- $0 })),
            scaling: { 2 &* $0 &* $1 }
        )
        #expect(Algebra.Law.Action.identity(of: doubling, over: [0, 3])?.elements == [3])
    }
}
