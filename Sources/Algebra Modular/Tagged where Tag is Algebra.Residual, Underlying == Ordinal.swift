#if Modular
    public import Algebra
    public import Cardinal
    internal import Carrier
    public import Ordinal
    public import Tagged

    extension Tagged where Tag: Algebra.Residual, Underlying == Ordinal {

        @inlinable
        public static var zero: Self {
            Self(_unchecked: Ordinal.zero % Tag.capacity)
        }

        @inlinable
        public static var one: Self {
            Self(_unchecked: Ordinal(UInt(1)) % Tag.capacity)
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
    }

    extension Tagged where Tag: Algebra.Residual, Underlying == Ordinal {

        @inlinable
        public static func - (lhs: Self, rhs: Self) -> Self {
            lhs.map { Algebra.Modular.subtract($0, rhs.underlying, modulus: _modulus) }
        }

        @inlinable
        public static func -= (lhs: inout Self, rhs: Self) {
            lhs = lhs - rhs
        }
    }

    extension Tagged where Tag: Algebra.Residual, Underlying == Ordinal {

        @inlinable
        public static prefix func - (value: Self) -> Self {
            value.negated
        }
    }

    extension Tagged where Tag: Algebra.Residual, Underlying == Ordinal {

        @inlinable
        public static func * (lhs: Self, rhs: Self) throws(Algebra.Modular.Error) -> Self {

            let (product, overflow) = lhs.underlying.rawValue.multipliedReportingOverflow(
                by: rhs.underlying.rawValue
            )
            guard !overflow else { throw .arithmetic }
            return Self(_unchecked: Ordinal(product % Tag.capacity.rawValue))
        }

        @inlinable
        public static func *= (lhs: inout Self, rhs: Self) throws(Algebra.Modular.Error) {
            lhs = try lhs * rhs
        }
    }
#endif
