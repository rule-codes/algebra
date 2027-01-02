import Algebra
import Testing

private enum Witness {
    static let monoid = Algebra.Monoid<Int>(identity: 0, combining: +)
    static let field = Algebra.Field<Bool>(
        additive: .init(group: .init(identity: false, combining: { $0 != $1 }, inverting: { $0 })),
        multiplicative: .init(monoid: .conjunction),
        reciprocal: { element throws(Algebra.Field<Bool>.Error) in
            guard element else { throw .nonInvertible }
            return element
        }
    )
}

@Suite struct `Algebra Sendable Tests` {
    @Test func `a structure held in a static let is read from a sendable closure`() {
        let read: @Sendable () -> (Int, Bool) = { (Witness.monoid.combining(2, 3), Witness.field.one) }
        let values = read()
        #expect(values == (5, true))
    }
}
