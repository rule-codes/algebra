extension Algebra.Monoid {

    @frozen
    public struct Commutative {

        public var monoid: Algebra.Monoid<Element>

        @inlinable
        public init(monoid: Algebra.Monoid<Element>) {
            self.monoid = monoid
        }
    }
}

extension Algebra.Monoid.Commutative {

    @inlinable
    public var identity: Element { monoid.identity }

    @inlinable
    public var combining: @Sendable (borrowing Element, borrowing Element) -> Element {
        monoid.combining
    }

    @inlinable
    public func callAsFunction(
        _ lhs: borrowing Element,
        _ rhs: borrowing Element
    ) -> Element {
        combining(lhs, rhs)
    }
}

extension Algebra.Monoid.Commutative {

    @inlinable
    public init(
        _ abelian: Algebra.Group<Element>.Abelian
    ) {
        self.init(monoid: .init(abelian))
    }
}

extension Algebra.Monoid.Commutative {

    @inlinable
    public init(_ commutativeRing: Algebra.Ring<Element>.Commutative) {
        self = commutativeRing.multiplicative
    }
}

extension Algebra.Monoid.Commutative {

    @inlinable
    public init(_ semiring: Algebra.Semiring<Element>) {
        self = semiring.additive
    }
}

extension Algebra.Monoid.Commutative: Swift.Sendable where Element: Swift.Sendable {}
