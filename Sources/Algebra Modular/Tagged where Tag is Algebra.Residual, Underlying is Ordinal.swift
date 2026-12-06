#if Modular
    internal import Addition
    public import Algebra
    public import Cardinal
    internal import Carrier
    public import Ordinal
    internal import Property
    internal import Subtraction
    public import Tagged

    extension Tagged where Tag: Algebra.Residual, Underlying == Ordinal {

        @inlinable
        public init(_ residue: Ordinal) throws(Algebra.Modular.Error) {
            guard residue < Tag.capacity else {
                throw .bounds(residue)
            }
            self.init(_unchecked: residue)
        }

        @inlinable
        package static var _modulus: Algebra.Modular.Modulus {
            .init(__unchecked: Tag.capacity)
        }

        @inlinable
        public static var zero: Self {
            Self(_unchecked: Ordinal.zero % Tag.capacity)
        }

        @inlinable
        public static var one: Self {
            Self(_unchecked: Ordinal(Cardinal.one) % Tag.capacity)
        }

        @inlinable
        public var negated: Self {
            map { Algebra.Modular.negate($0, modulus: Self._modulus) }
        }
    }

    extension Tagged where Tag: Algebra.Residual, Underlying == Ordinal {

        @inlinable
        public static func + (lhs: Self, rhs: Self) -> Self {
            lhs.map { Algebra.Modular.add($0, rhs.underlying, modulus: _modulus) }
        }

        @inlinable
        public static func += (lhs: inout Self, rhs: Self) {
            lhs = lhs + rhs
        }

        @inlinable
        public static func - (lhs: Self, rhs: Self) -> Self {
            lhs.map { Algebra.Modular.subtract($0, rhs.underlying, modulus: _modulus) }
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
        public static func * (lhs: Self, rhs: Self) throws(Algebra.Modular.Error) -> Self {
            try Self(_unchecked: Ordinal(lhs.underlying, times: rhs.underlying, modulo: Tag.capacity))
        }

        @inlinable
        public static func *= (lhs: inout Self, rhs: Self) throws(Algebra.Modular.Error) {
            lhs = try lhs * rhs
        }
    }

    extension Tagged where Tag: Algebra.Residual, Underlying == Ordinal {

        @inlinable
        public static var ring: Algebra.Ring<Self>.Commutative? {
            let capacity = Tag.capacity
            guard capacity > Cardinal.zero else { return nil }
            let bound = Ordinal(capacity.subtract.saturating(Cardinal.one))
            do {
                _ = try Ordinal(bound, times: bound, modulo: capacity)
            } catch {
                return nil
            }
            return .init(
                ring: .init(
                    additive: .init(
                        group: .init(
                            identity: Self.zero,
                            combining: { $0 + $1 },
                            inverting: { $0.negated }
                        )
                    ),
                    multiplicative: .init(
                        identity: Self.one,
                        combining: { lhs, rhs in
                            lhs.map { Ordinal(fullWidth: $0, times: rhs.underlying, modulo: Tag.capacity) }
                        }
                    )
                )
            )
        }

        @inlinable
        public static var semiring: Algebra.Semiring<Self>.Commutative? {
            ring?.semiring
        }

        @inlinable
        public static func field() -> Algebra.Field<Self>? {
            let capacity = Tag.capacity
            guard capacity > Cardinal.one else { return nil }
            guard isPrime(capacity) else { return nil }
            guard let ring else { return nil }
            return .init(
                additive: ring.ring.additive,
                multiplicative: .init(monoid: ring.ring.multiplicative),
                reciprocal: { element throws(Algebra.Field<Self>.Error) in
                    guard element.underlying != Ordinal.zero else { throw .nonInvertible }
                    return Self(_unchecked: Ordinal(inverting: element.underlying, modulo: capacity))
                }
            )
        }

        @inlinable
        package static func isPrime(_ capacity: Cardinal) -> Bool {
            let n = Int(bitPattern: capacity)
            guard n >= 2 else { return false }
            guard n >= 4 else { return true }
            guard !n.isMultiple(of: 2) else { return false }
            var i = 3
            while i <= n / i {
                if n.isMultiple(of: i) { return false }
                i += 2
            }
            return true
        }
    }
#endif
