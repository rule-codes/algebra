#if Modular
    public import Cardinal
    public import Ordinal

    extension Ordinal {

        @inlinable
        init(_ a: Ordinal, plus b: Ordinal, modulo modulus: Cardinal) {
            let m = modulus.rawValue
            let sum = (a.rawValue % m).addingReportingOverflow(b.rawValue % m)
            self.init(sum.overflow || sum.partialValue >= m ? sum.partialValue &- m : sum.partialValue)
        }

        @inlinable
        init(_ a: Ordinal, minus b: Ordinal, modulo modulus: Cardinal) {
            let m = modulus.rawValue
            let lhs = a.rawValue % m
            let rhs = b.rawValue % m
            self.init(lhs >= rhs ? lhs - rhs : lhs &- rhs &+ m)
        }

        @inlinable
        init(negating a: Ordinal, modulo modulus: Cardinal) {
            let m = modulus.rawValue
            let r = a.rawValue % m
            self.init(r == UInt.zero ? r : m - r)
        }

        @inlinable
        init(_ a: Ordinal, times b: Ordinal, modulo modulus: Cardinal) {
            let m = modulus.rawValue
            let product = (a.rawValue % m).multipliedFullWidth(by: b.rawValue % m)
            self.init(m.dividingFullWidth(product).remainder)
        }

        @inlinable
        init(_ base: Ordinal, power exponent: UInt, modulo modulus: Cardinal) {
            var result = Ordinal(UInt(1) % modulus.rawValue)
            var square = base
            var remaining = exponent
            while remaining > 0 {
                if !remaining.isMultiple(of: 2) {
                    result = Ordinal(result, times: square, modulo: modulus)
                }
                square = Ordinal(square, times: square, modulo: modulus)
                remaining >>= 1
            }
            self = result
        }
    }
#endif
