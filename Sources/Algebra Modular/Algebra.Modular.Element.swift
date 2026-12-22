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
            .init(__unchecked: Residue.capacity)
        }

        @inlinable
        public static var zero: Self {
            Self(unchecked: Ordinal.zero % Residue.capacity)
        }

        @inlinable
        public static var one: Self {
            Self(unchecked: Ordinal(Cardinal.one) % Residue.capacity)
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
            Self(unchecked: Ordinal(lhs.underlying, times: rhs.underlying, modulo: Residue.capacity))
        }

        @inlinable
        public static func *= (lhs: inout Self, rhs: Self) {
            lhs = lhs * rhs
        }
    }

    extension Algebra.Modular.Element {

        @inlinable
        public static var ring: Algebra.Ring<Self>.Commutative {
            .init(
                ring: .init(
                    additive: .init(
                        group: .init(
                            identity: Self.zero,
                            combining: { $0 + $1 },
                            inverting: { $0.negated }
                        )
                    ),
                    multiplicative: .init(identity: Self.one, combining: { $0 * $1 })
                )
            )
        }

        @inlinable
        public static var semiring: Algebra.Semiring<Self>.Commutative {
            ring.semiring
        }

        @inlinable
        public static func field() -> Algebra.Field<Self>? {
            let capacity = Residue.capacity
            guard capacity.isPrime else { return nil }
            let ring = Self.ring
            return .init(
                additive: ring.ring.additive,
                multiplicative: .init(monoid: ring.ring.multiplicative),
                reciprocal: { element throws(Algebra.Field<Self>.Error) in
                    guard element.underlying != Ordinal.zero else { throw .nonInvertible }
                    return Self(
                        unchecked: Ordinal(
                            element.underlying,
                            power: capacity.rawValue - 2,
                            modulo: capacity
                        )
                    )
                }
            )
        }
    }
#endif
