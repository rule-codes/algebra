import Testing

@testable import Algebra

private enum Lattice {}

extension Lattice {
    @Suite
    struct `Lattices preserve join meet bounds and induced ordering` {
    }
}

extension Lattice.`Lattices preserve join meet bounds and induced ordering` {

    @Test
    func `join is max, meet is min for the min/max lattice`() {
        let l = Algebra.Lattice<Int>.ordered(bottom: .min, top: .max)
        #expect(l.join(3, 7) == 7)
        #expect(l.meet(3, 7) == 3)
    }

    @Test
    func `convenience init wires bounds and operations`() {
        let l = Algebra.Lattice<Int>(
            bottom: .min,
            join: { Swift::max($0, $1) },
            top: .max,
            meet: { Swift::min($0, $1) }
        )
        #expect(l.bottom == .min)
        #expect(l.top == .max)
        #expect(l.join(2, 9) == 9)
        #expect(l.meet(2, 9) == 2)
    }
}

extension Lattice.`Lattices preserve join meet bounds and induced ordering` {

    static var l: Algebra.Lattice<Int> {
        .ordered(bottom: .min, top: .max)
    }

    @Test
    func `join and meet are idempotent`() {
        for a in [0, 1, 42, -7, Int.max] {
            #expect(
                Lattice.`Lattices preserve join meet bounds and induced ordering`.l.join(a, a) == a
            )
            #expect(
                Lattice.`Lattices preserve join meet bounds and induced ordering`.l.meet(a, a) == a
            )
        }
    }

    @Test
    func `join and meet are commutative`() {
        #expect(
            Lattice.`Lattices preserve join meet bounds and induced ordering`.l.join(3, 7)
                == Lattice.`Lattices preserve join meet bounds and induced ordering`.l.join(7, 3)
        )
        #expect(
            Lattice.`Lattices preserve join meet bounds and induced ordering`.l.meet(3, 7)
                == Lattice.`Lattices preserve join meet bounds and induced ordering`.l.meet(7, 3)
        )
    }

    @Test
    func `absorption holds — a join (a meet b) == a`() {
        let l = Self.l
        for a in [0, 1, 42, -7] {
            for b in [3, 9, -2, 100] {
                #expect(l.join(a, l.meet(a, b)) == a)
                #expect(l.meet(a, l.join(a, b)) == a)
            }
        }
    }
}

extension Lattice.`Lattices preserve join meet bounds and induced ordering` {

    @Test
    func `bottom is the join identity`() {
        let l = Algebra.Lattice<Int>.ordered(bottom: .min, top: .max)
        for a in [0, 1, 42, -7, Int.max] {
            #expect(l.join(l.bottom, a) == a)
        }
    }

    @Test
    func `top is the meet identity`() {
        let l = Algebra.Lattice<Int>.ordered(bottom: .min, top: .max)
        for a in [0, 1, 42, -7, Int.min] {
            #expect(l.meet(l.top, a) == a)
        }
    }
}

extension Lattice.`Lattices preserve join meet bounds and induced ordering` {

    @Test
    func `leq matches the numeric order for the min/max lattice`() {
        let l = Algebra.Lattice<Int>.ordered(bottom: .min, top: .max)
        #expect(l.leq(3, 7) == true)
        #expect(l.leq(7, 3) == false)
        #expect(l.leq(5, 5) == true)
    }
}

extension Lattice.`Lattices preserve join meet bounds and induced ordering` {

    @Test
    func `the order is the one where join gives the upper and meet the lower element`() {
        let l = Algebra.Lattice<Int>.ordered(bottom: .min, top: .max)
        for a in [1, 2, 3] {
            for b in [1, 2, 3] {
                #expect(l.leq(a, b) == (l.join(a, b) == b))
                #expect(l.leq(a, b) == (l.meet(a, b) == a))
            }
        }
    }

    @Test
    func `An ordered lattice's bottom and top must bound every element, and nothing checks it`() {
        let digits = Algebra.Lattice<Int>.ordered(bottom: 0, top: 10)
        #expect(digits.join(digits.bottom, -1) == 0)
        #expect(digits.meet(digits.top, 20) == 10)
    }
}
