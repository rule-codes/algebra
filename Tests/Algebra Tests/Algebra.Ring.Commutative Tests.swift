import Testing

@testable import Algebra

private enum Commutative {}

extension Commutative {
    @Suite
    struct `Commutative rings preserve ring operations and commutative multiplication` {
    }
}

extension Commutative.`Commutative rings preserve ring operations and commutative multiplication` {
    static var intCommutativeRing: Algebra.Ring<Int>.Commutative {
        .init(
            ring: .init(
                additive: .init(
                    group: .init(
                        identity: 0,
                        combining: { $0 &+ $1 },
                        inverting: { 0 &- $0 }
                    )
                ),
                multiplicative: .init(identity: 1, combining: { $0 &* $1 })
            )
        )
    }

    @Test
    func `init wraps ring`() {
        let commutative = Self.intCommutativeRing
        #expect(commutative.ring.zero == 0)
        #expect(commutative.ring.one == 1)
    }

    @Test
    func `zero delegates to underlying ring`() {
        let commutative = Self.intCommutativeRing
        #expect(commutative.zero == 0)
    }

    @Test
    func `one delegates to underlying ring`() {
        let commutative = Self.intCommutativeRing
        #expect(commutative.one == 1)
    }

    @Test
    func `adding delegates to underlying ring`() {
        let commutative = Self.intCommutativeRing
        #expect(commutative.adding(3, 4) == 7)
    }

    @Test
    func `negating delegates to underlying ring`() {
        let commutative = Self.intCommutativeRing
        #expect(commutative.negating(5) == -5)
    }

    @Test
    func `multiplying delegates to underlying ring`() {
        let commutative = Self.intCommutativeRing
        #expect(commutative.multiplying(3, 4) == 12)
    }

    @Test
    func `The underlying commutative ring exposes additive identity zero`() {
        let commutative = Self.intCommutativeRing
        #expect(commutative.ring.additive.identity == 0)
    }

    @Test
    func `A commutative ring projects to a multiplicative monoid with identity one`() {
        let commutative = Self.intCommutativeRing
        let monoid = Algebra.Monoid<Int>.Commutative(commutative)
        #expect(monoid.identity == 1)
    }
}

extension Commutative.`Commutative rings preserve ring operations and commutative multiplication` {
    @Test
    func `multiplicative commutativity holds`() {
        let commutative = Commutative
            .`Commutative rings preserve ring operations and commutative multiplication`
            .intCommutativeRing
        #expect(commutative.multiplying(3, 4) == commutative.multiplying(4, 3))
    }
}

extension Commutative.`Commutative rings preserve ring operations and commutative multiplication` {
    static var additive: Algebra.Group<Int>.Abelian {
        .init(group: .init(identity: 0, combining: { $0 + $1 }, inverting: { -$0 }))
    }

    static var integers: Algebra.Ring<Int>.Commutative {
        .init(ring: .init(additive: additive, multiplicative: .init(identity: 1, combining: { $0 * $1 })))
    }

    @Test
    func `calling a group, an abelian group or a monoid combines its arguments`() {
        let group = Self.additive.group
        #expect(group(2, 3) == 5)
        #expect(Self.additive(2, 3) == 5)
        #expect(group.monoid(4, 5) == 9)
        #expect(Self.additive.commutative(6, 7) == 13)
    }

    @Test
    func `a commutative ring subtracts and exposes its two structures`() {
        let ring = Self.integers
        #expect(ring.subtracting(3, 10) == -7)
        #expect(ring.ring.subtracting(10, 3) == 7)
        #expect(ring.additive.identity == 0)
        #expect(ring.multiplicative.combining(3, 4) == 12)
    }

    @Test
    func `the semiring of a commutative ring keeps addition and multiplication`() {
        let semiring = Self.integers.semiring
        #expect(semiring.additive.combining(2, 3) == 5)
        #expect(semiring.multiplicative.combining(2, 3) == 6)
    }

    @Test
    func `the semigroup of a semilattice joins as the semilattice does`() {
        let maximum = Algebra.Semilattice<Int>.maximum(bottom: 0)
        #expect(maximum.semigroup(3, 8) == 8)
    }

    @Test
    func `the truth of a boolean algebra is the top of its lattice`() {
        let boolean = Algebra.Boolean<Bool>(
            falsity: false,
            disjunction: { $0 || $1 },
            truth: true,
            conjunction: { $0 && $1 },
            negation: { !$0 }
        )
        #expect(boolean.truth)
        #expect(boolean.truth == boolean.lattice.top)
    }

    @Test
    func `a vector space adds, subtracts, negates and scales, and is a module over its field's ring`() throws {
        let scalars = Algebra.Field<Double>(
            additive: .init(group: .init(identity: 0, combining: { $0 + $1 }, inverting: { -$0 })),
            multiplicative: .init(monoid: .init(identity: 1, combining: { $0 * $1 })),
            reciprocal: { value throws(Algebra.Field<Double>.Error) in
                guard value != 0 else { throw .nonInvertible }
                return 1 / value
            }
        )
        let space = Algebra.Vector.Space<Double, Int>(
            scalars: scalars,
            vectors: Self.additive,
            scaling: { Int($0) * $1 }
        )
        #expect(space.zero == 0)
        #expect(space.adding(2, 3) == 5)
        #expect(space.subtracting(2, 3) == -1)
        #expect(space.negating(4) == -4)
        let module = space.module
        #expect(module.one == 1)
        #expect(module.scaling(3, 7) == 21)
        #expect(module.adding(1, 2) == 3)
    }
}
