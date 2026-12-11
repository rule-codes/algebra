import Algebra
import Testing

enum `Algebra.Boolean Tests` {}

extension `Algebra.Boolean Tests` {
    @Suite
    struct `Boolean algebra operations agree with their algebraic views` {

        let boolean = Algebra.Boolean<Bool>(
            falsity: false,
            disjunction: { $0 || $1 },
            truth: true,
            conjunction: { $0 && $1 },
            negation: { !$0 }
        )

        @Test
        func `connectives have their Boolean semantics`() {
            #expect(boolean.disjunction(false, true))
            #expect(!boolean.conjunction(true, false))
            #expect(boolean.negation(false))
            #expect(boolean.exclusive(true, false))
            #expect(!boolean.exclusive(true, true))
            #expect(!boolean.implication(true, false))
            #expect(boolean.equivalence(true, true))
        }

        @Test
        func `algebraic views preserve the same operations`() {
            #expect(boolean.lattice.bottom == false)
            #expect(boolean.lattice.top == true)
            #expect(boolean.semiring.adding(false, true))
            #expect(!boolean.semiring.multiplying(true, false))
            #expect(boolean.ring.adding(true, false))
            #expect(!boolean.ring.adding(true, true))
        }
    }
}

extension `Algebra.Boolean Tests` {
    @Suite
    struct `Boolean algebra derives its connectives from join, meet and complement` {

        let sets = Algebra.Boolean<UInt8>(
            falsity: 0,
            disjunction: { $0 | $1 },
            truth: .max,
            conjunction: { $0 & $1 },
            negation: { ~$0 }
        )

        let samples: [UInt8] = [0, 0b0011, 0b0101, 0b1100, .max]

        @Test
        func `Exclusive, implication and equivalence are derived from join, meet and complement`() {
            for a in samples {
                for b in samples {
                    #expect(sets.exclusive(a, b) == (a | b) & ~(a & b))
                    #expect(sets.implication(a, b) == ~a | b)
                    #expect(sets.equivalence(a, b) == ~sets.exclusive(a, b))
                }
            }
        }

        @Test
        func `The semiring adds with join and the ring adds with exclusive, each multiplying with meet`() {
            for a in samples {
                for b in samples {
                    #expect(sets.semiring.adding(a, b) == a | b)
                    #expect(sets.semiring.multiplying(a, b) == a & b)
                    #expect(sets.ring.adding(a, b) == sets.exclusive(a, b))
                    #expect(sets.ring.multiplying(a, b) == a & b)
                }
            }
        }

        @Test
        func `Every element of the Boolean ring is its own additive inverse`() {
            for a in samples {
                #expect(sets.ring.negating(a) == a)
                #expect(sets.ring.adding(a, a) == sets.falsity)
            }
        }
    }
}
