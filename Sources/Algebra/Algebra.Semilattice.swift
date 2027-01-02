extension Algebra {

    @frozen
    public struct Semilattice<Element> {

        public var monoid: Algebra.Monoid<Element>.Commutative

        @inlinable
        public init(monoid: Algebra.Monoid<Element>.Commutative) {
            self.monoid = monoid
        }
    }
}

extension Algebra.Semilattice {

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

extension Algebra.Semilattice {

    @inlinable
    public init(
        identity: Element,
        combining: @escaping @Sendable (borrowing Element, borrowing Element) -> Element
    ) {
        self.init(monoid: .init(monoid: .init(identity: identity, combining: combining)))
    }
}

extension Algebra.Semilattice where Element: Comparable & SendableMetatype {

    @inlinable
    public static func maximum(bottom: Element) -> Self {
        .init(identity: bottom, combining: { Swift::max($0, $1) })
    }

    @inlinable
    public static func minimum(top: Element) -> Self {
        .init(identity: top, combining: { Swift::min($0, $1) })
    }
}

extension Algebra.Semilattice {

    @inlinable
    public var semigroup: Algebra.Semigroup<Element> { .init(self) }
}

extension Algebra.Semilattice: Swift.Sendable where Element: Swift.Sendable {}
