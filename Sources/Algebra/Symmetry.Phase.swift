#if Symmetry
    public import Symmetry

    extension Symmetry.Phase {

        @inlinable
        public static var group: Algebra.Group<Symmetry.Phase>.Abelian {
            .init(
                group: .init(
                    identity: .zero,
                    combining: { lhs, rhs in
                        switch rhs {
                        case .zero: lhs
                        case .quarter: lhs.turned
                        case .half: lhs.turned.turned
                        case .threeQuarter: lhs.turned.turned.turned
                        }
                    },
                    inverting: { phase in
                        switch phase {
                        case .zero: .zero
                        case .quarter: .threeQuarter
                        case .half: .half
                        case .threeQuarter: .quarter
                        }
                    }
                )
            )
        }

        @inlinable
        package var turned: Symmetry.Phase {
            switch self {
            case .zero: .quarter
            case .quarter: .half
            case .half: .threeQuarter
            case .threeQuarter: .zero
            }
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
