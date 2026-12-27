#if Modular
    public import Algebra
    public import Ordinal

    extension Ordinal {

        @inlinable
        init(_ a: Ordinal, modulo modulus: Algebra.Modular.Modulus) {
            self.init(modulus.remainder(of: a.rawValue))
        }

        @inlinable
        init(_ a: Ordinal, plus b: Ordinal, modulo modulus: Algebra.Modular.Modulus) {
            let m = modulus.order
            let sum = modulus.remainder(of: a.rawValue).addingReportingOverflow(modulus.remainder(of: b.rawValue))
            self.init(sum.overflow || sum.partialValue >= m ? sum.partialValue &- m : sum.partialValue)
        }

        @inlinable
        init(_ a: Ordinal, minus b: Ordinal, modulo modulus: Algebra.Modular.Modulus) {
            let m = modulus.order
            let lhs = modulus.remainder(of: a.rawValue)
            let rhs = modulus.remainder(of: b.rawValue)
            self.init(lhs >= rhs ? lhs - rhs : lhs &- rhs &+ m)
        }

        @inlinable
        init(negating a: Ordinal, modulo modulus: Algebra.Modular.Modulus) {
            let m = modulus.order
            let r = modulus.remainder(of: a.rawValue)
            self.init(r == UInt.zero ? r : m &- r)
        }

        @inlinable
        init(_ a: Ordinal, times b: Ordinal, modulo modulus: Algebra.Modular.Modulus) {
            let m = modulus.order
            let product = modulus.remainder(of: a.rawValue).multipliedFullWidth(by: modulus.remainder(of: b.rawValue))
            self.init(m.dividingFullWidth(product).remainder)
        }

        @inlinable
        init(_ base: Ordinal, power exponent: UInt, modulo modulus: Algebra.Modular.Modulus) {
            var result = Ordinal(modulus.remainder(of: 1))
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
