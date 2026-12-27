#if Modular
    public import Algebra
    public import Cardinal
    public import Ordinal

    extension Algebra.Modular {

        public struct Element<Residue: Algebra.Residual>: Hashable, Comparable, Sendable {

            public let underlying: Ordinal

            @inlinable
            public init(_ residue: Ordinal) throws(Algebra.Modular.Error) {
                guard residue < Residue.capacity else {
                    throw .bounds(residue)
                }
                self.init(unchecked: residue)
            }

            @usableFromInline
            init(unchecked residue: Ordinal) {
                self.underlying = residue
            }
        }
    }

    extension Algebra.Modular.Element {

        @inlinable
        static var modulus: Algebra.Modular.Modulus {
            .init(ofInhabited: Residue.capacity)
        }

        @inlinable
        public static var zero: Self {
            get throws(Algebra.Modular.Error) { try Self(Ordinal.zero) }
        }

        @inlinable
        public static var one: Self {
            get throws(Algebra.Modular.Error) {
                try Self(Residue.capacity == Cardinal.one ? Ordinal.zero : Ordinal(Cardinal.one))
            }
        }

        @inlinable
        public var negated: Self {
            Self(unchecked: Algebra.Modular.negate(underlying, modulus: Self.modulus))
        }
    }

    extension Algebra.Modular.Element {

        @inlinable
        public static func < (lhs: Self, rhs: Self) -> Bool {
            lhs.underlying < rhs.underlying
        }

        @inlinable
        public static func + (lhs: Self, rhs: Self) -> Self {
            Self(unchecked: Algebra.Modular.add(lhs.underlying, rhs.underlying, modulus: modulus))
        }

        @inlinable
        public static func += (lhs: inout Self, rhs: Self) {
            lhs = lhs + rhs
        }

        @inlinable
        public static func - (lhs: Self, rhs: Self) -> Self {
            Self(unchecked: Algebra.Modular.subtract(lhs.underlying, rhs.underlying, modulus: modulus))
        }

        @inlinable
        public static func -= (lhs: inout Self, rhs: Self) {
            lhs = lhs - rhs
        }

        @inlinable
        public static prefix func - (value: Self) -> Self {
            value.negated
        }

        @inlinable
        public static func * (lhs: Self, rhs: Self) -> Self {
            Self(unchecked: Ordinal(lhs.underlying, times: rhs.underlying, modulo: modulus))
        }

        @inlinable
        public static func *= (lhs: inout Self, rhs: Self) {
            lhs = lhs * rhs
        }
    }

    extension Algebra.Modular.Element {

        @inlinable
        public static var ring: Algebra.Ring<Self>.Commutative {
            get throws(Algebra.Modular.Error) {
                .init(
                    ring: .init(
                        additive: .init(
                            group: .init(
                                identity: try Self.zero,
                                combining: { $0 + $1 },
                                inverting: { $0.negated }
                            )
                        ),
                        multiplicative: .init(identity: try Self.one, combining: { $0 * $1 })
                    )
                )
            }
        }

        @inlinable
        public static var semiring: Algebra.Semiring<Self>.Commutative {
            get throws(Algebra.Modular.Error) { try ring.semiring }
        }

        @inlinable
        public static func field() -> Algebra.Field<Self>? {
            do throws(Algebra.Modular.Error) {
                let ring = try Self.ring
                let modulus = Self.modulus
                guard modulus.isPrime else { return nil }
                return .init(
                    additive: ring.ring.additive,
                    multiplicative: .init(monoid: ring.ring.multiplicative),
                    reciprocal: { element throws(Algebra.Field<Self>.Error) in
                        guard element.underlying != Ordinal.zero else { throw .nonInvertible }
                        return Self(
                            unchecked: Ordinal(element.underlying, power: modulus.order &- 2, modulo: modulus)
                        )
                    }
                )
            } catch {
                return nil
            }
        }
    }
#endif
