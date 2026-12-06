#if Symmetry
    public import Symmetry

    extension Symmetry.Phase {

        @inlinable
        public static var group: Algebra.Group<Symmetry.Phase>.Abelian {
            .init(
                group: .init(
                    identity: .zero,
                    combining: { lhs, rhs in

                        guard let result = Symmetry.Phase(degrees: lhs.degrees + rhs.degrees) else {
                            preconditionFailure("a sum of quarter turns is a quarter turn")
                        }
                        return result
                    },
                    inverting: { phase in

                        guard let result = Symmetry.Phase(degrees: -phase.degrees) else {
                            preconditionFailure("a negated quarter turn is a quarter turn")
                        }
                        return result
                    }
                )
            )
        }

        @inlinable
        public func composed(with other: Symmetry.Phase) -> Symmetry.Phase {
            Self.group.combining(self, other)
        }

        @inlinable
        public var inverse: Symmetry.Phase {
            Self.group.inverting(self)
        }
    }

    extension Symmetry.Phase {

        @inlinable
        public var next: Symmetry.Phase {
            Self.group.combining(self, .quarter)
        }

        @inlinable
        public var previous: Symmetry.Phase {
            Self.group.combining(self, .threeQuarter)
        }

        @inlinable
        public var opposite: Symmetry.Phase {
            Self.group.combining(self, .half)
        }

        @inlinable
        public static prefix func ! (value: Symmetry.Phase) -> Symmetry.Phase {
            value.opposite
        }
    }
#endif
