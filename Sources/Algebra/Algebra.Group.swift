extension Algebra {

    @frozen
    public struct Group<Element> {

        public var identity: Element

        public var combining: @Sendable (borrowing Element, borrowing Element) -> Element

        public var inverting: @Sendable (borrowing Element) -> Element

        @inlinable
        public init(
            identity: Element,
            combining: @escaping @Sendable (borrowing Element, borrowing Element) -> Element,
            inverting: @escaping @Sendable (borrowing Element) -> Element
        ) {
            self.identity = identity
            self.combining = combining
            self.inverting = inverting
        }

    }
}

extension Algebra.Group {
    @inlinable
    public func callAsFunction(
        _ lhs: borrowing Element,
        _ rhs: borrowing Element
    ) -> Element {
        combining(lhs, rhs)
    }
}

extension Algebra.Group {

    @inlinable
    public var monoid: Algebra.Monoid<Element> { .init(self) }

    @inlinable
    public var semigroup: Algebra.Semigroup<Element> { .init(self) }

    @inlinable
    public var magma: Algebra.Magma<Element> { .init(self) }
}

extension Algebra.Group: Swift.Sendable where Element: Swift.Sendable {}
