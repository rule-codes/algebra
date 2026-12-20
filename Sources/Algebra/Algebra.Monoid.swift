extension Algebra {

    @frozen
    public struct Monoid<Element> {

        public var identity: Element

        public var combining: (borrowing Element, borrowing Element) -> Element

        @inlinable
        public init(
            identity: Element,
            combining: @escaping (borrowing Element, borrowing Element) -> Element
        ) {
            self.identity = identity
            self.combining = combining
        }

    }
}

extension Algebra.Monoid {
    @inlinable
    public func callAsFunction(
        _ lhs: borrowing Element,
        _ rhs: borrowing Element
    ) -> Element {
        combining(lhs, rhs)
    }
}

extension Algebra.Monoid {

    @inlinable
    public var semigroup: Algebra.Semigroup<Element> { .init(self) }

    @inlinable
    public var magma: Algebra.Magma<Element> { .init(self) }
}

extension Algebra.Monoid {
    public func transported<Other>(
        to forward: @escaping (Element) -> Other,
        from backward: @escaping (Other) -> Element
    ) -> Algebra.Monoid<Other> {
        .init(
            identity: forward(identity),
            combining: { lhs, rhs in
                forward(self.combining(backward(lhs), backward(rhs)))
            }
        )
    }
}

extension Algebra.Monoid {

    @inlinable
    public init(_ group: Algebra.Group<Element>) {
        self.init(identity: group.identity, combining: group.combining)
    }
}

extension Algebra.Monoid {

    @inlinable
    public init(
        _ abelian: Algebra.Group<Element>.Abelian
    ) {
        self.init(identity: abelian.group.identity, combining: abelian.group.combining)
    }
}
