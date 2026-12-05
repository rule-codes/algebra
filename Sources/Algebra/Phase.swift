#if Symmetry
    public import Symmetry

    extension Symmetry.Phase {

        @inlinable
        public static var group: Algebra.Group<Symmetry.Phase>.Abelian {
            .init(
                group: .init(
                    identity: .zero,
                    combining: { lhs, rhs in

                        guard let result = Symmetry.Phase(rawValue: (lhs.rawValue + rhs.rawValue) % 4) else {
                            preconditionFailure("Phase rawValue mod 4 is always in 0...3")
                        }
                        return result
                    },
                    inverting: { phase in

                        guard let result = Symmetry.Phase(rawValue: (4 - phase.rawValue) % 4) else {
                            preconditionFailure("Phase rawValue mod 4 is always in 0...3")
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
