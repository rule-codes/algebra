extension Algebra {

    @frozen
    public struct Magma<Element: ~Copyable & ~Escapable> {

        public var combining: @Sendable (borrowing Element, borrowing Element) -> Element

        @inlinable
        public init(
            combining: @escaping @Sendable (borrowing Element, borrowing Element) -> Element
        ) {
            self.combining = combining
        }

    }
}

extension Algebra.Magma where Element: ~Copyable & ~Escapable {
    @inlinable
    public func callAsFunction(
        _ lhs: borrowing Element,
        _ rhs: borrowing Element
    ) -> Element {
        combining(lhs, rhs)
    }
}

extension Algebra.Magma {

    @inlinable
    public init(_ group: Algebra.Group<Element>) {
        self.init(combining: group.combining)
    }
}

extension Algebra.Magma {

    @inlinable
    public init(_ monoid: Algebra.Monoid<Element>) {
        self.init(combining: monoid.combining)
    }
}

extension Algebra.Magma {

    @inlinable
    public init(_ semigroup: Algebra.Semigroup<Element>) {
        self.init(combining: semigroup.combining)
    }
}

extension Algebra.Magma: Swift.Sendable where Element: Swift.Sendable & ~Copyable & ~Escapable {}
