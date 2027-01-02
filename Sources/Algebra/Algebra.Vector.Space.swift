extension Algebra.Vector {

    @frozen
    public struct Space<Scalar, Element> {

        public var module: Algebra.Module<Scalar, Element>

        public var reciprocal: @Sendable (borrowing Scalar) throws(Algebra.Field<Scalar>.Error) -> Scalar

        @inlinable
        public init(
            module: Algebra.Module<Scalar, Element>,
            reciprocal:
                @escaping @Sendable (borrowing Scalar) throws(Algebra.Field<Scalar>.Error) -> Scalar
        ) {
            self.module = module
            self.reciprocal = reciprocal
        }
    }
}

extension Algebra.Vector.Space {

    @inlinable
    public init(
        scalars: Algebra.Field<Scalar>,
        vectors: Algebra.Group<Element>.Abelian,
        scaling: @escaping @Sendable (borrowing Scalar, borrowing Element) -> Element
    ) {
        self.init(
            module: .init(scalars: scalars.ring.ring, vectors: vectors, scaling: scaling),
            reciprocal: scalars.reciprocal
        )
    }
}

extension Algebra.Vector.Space {

    @inlinable
    public var scalars: Algebra.Field<Scalar> {
        .init(ring: .init(ring: module.scalars), reciprocal: reciprocal)
    }

    @inlinable
    public var vectors: Algebra.Group<Element>.Abelian { module.vectors }

    @inlinable
    public var scaling: @Sendable (borrowing Scalar, borrowing Element) -> Element { module.scaling }

    @inlinable
    public var zero: Element { vectors.identity }

    @inlinable
    public func adding(_ lhs: borrowing Element, _ rhs: borrowing Element) -> Element {
        vectors.combining(lhs, rhs)
    }

    @inlinable
    public func subtracting(_ lhs: borrowing Element, _ rhs: borrowing Element) -> Element {
        vectors.combining(lhs, vectors.inverting(rhs))
    }

    @inlinable
    public func negating(_ vector: borrowing Element) -> Element {
        vectors.inverting(vector)
    }
}

extension Algebra.Vector.Space: Swift.Sendable where Scalar: Swift.Sendable, Element: Swift.Sendable {}
