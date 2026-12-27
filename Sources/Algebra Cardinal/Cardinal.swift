#if Cardinal
    public import Algebra
    public import Cardinal

    extension Cardinal {

        @inlinable
        public static var monoid: Algebra.Monoid<Self>.Commutative {
            .init(
                monoid: .init(
                    identity: Cardinal(UInt.zero),
                    combining: { $0.add.saturating($1) }
                )
            )
        }
    }
#endif
