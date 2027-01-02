extension Algebra {

    @frozen
    public struct Field<Element> {

        public var ring: Algebra.Ring<Element>.Commutative

        public var reciprocal: @Sendable (borrowing Element) throws(Algebra.Field<Element>.Error) -> Element

        @inlinable
        public init(
            ring: Algebra.Ring<Element>.Commutative,
            reciprocal:
                @escaping @Sendable (borrowing Element) throws(Algebra.Field<Element>.Error) -> Element
        ) {
            self.ring = ring
            self.reciprocal = reciprocal
        }
    }
}

extension Algebra.Field {

    @inlinable
    public init(
        additive: Algebra.Group<Element>.Abelian,
        multiplicative: Algebra.Monoid<Element>.Commutative,
        reciprocal:
            @escaping @Sendable (borrowing Element) throws(Algebra.Field<Element>.Error) -> Element
    ) {
        self.init(
            ring: .init(ring: .init(additive: additive, multiplicative: multiplicative.monoid)),
            reciprocal: reciprocal
        )
    }
}

extension Algebra.Field {

    @inlinable
    public var additive: Algebra.Group<Element>.Abelian { ring.additive }

    @inlinable
    public var multiplicative: Algebra.Monoid<Element>.Commutative { ring.multiplicative }

    @inlinable
    public var zero: Element { additive.identity }

    @inlinable
    public var one: Element { multiplicative.identity }

    @inlinable
    public func adding(_ lhs: borrowing Element, _ rhs: borrowing Element) -> Element {
        additive.combining(lhs, rhs)
    }

    @inlinable
    public func negating(_ element: borrowing Element) -> Element {
        additive.inverting(element)
    }

    @inlinable
    public func subtracting(_ lhs: borrowing Element, _ rhs: borrowing Element) -> Element {
        additive.combining(lhs, additive.inverting(rhs))
    }

    @inlinable
    public func multiplying(_ lhs: borrowing Element, _ rhs: borrowing Element) -> Element {
        multiplicative.combining(lhs, rhs)
    }

    @inlinable
    public func dividing(
        _ lhs: borrowing Element,
        _ rhs: borrowing Element
    ) throws(Algebra.Field<Element>.Error) -> Element {
        multiplying(lhs, try reciprocal(rhs))
    }

    @inlinable
    public func unit(
        _ element: consuming Element
    ) throws(Algebra.Field<Element>.Error) -> Unit {
        let inv = try reciprocal(element)
        return Unit(element: element, inverse: inv)
    }

    @inlinable
    public var unit: Algebra.Group<Unit>.Abelian {
        let combine = multiplicative.combining
        return .init(
            group: .init(
                identity: Unit(element: multiplicative.identity, inverse: multiplicative.identity),
                combining: { lhs, rhs in
                    Unit(
                        element: combine(lhs.element, rhs.element),
                        inverse: combine(lhs.inverse, rhs.inverse)
                    )
                },
                inverting: { u in
                    Unit(element: u.inverse, inverse: u.element)
                }
            )
        )
    }
}

extension Algebra.Field: Swift.Sendable where Element: Swift.Sendable {}
