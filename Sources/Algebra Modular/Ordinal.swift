#if Modular
    public import Algebra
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
        init(_ a: Ordinal, times b: Ordinal, modulo modulus: Cardinal) throws(Algebra.Modular.Error) {
            let lhs = a.rawValue
            let (product, overflow) = lhs.multipliedReportingOverflow(by: b.rawValue)
            guard !overflow else { throw .arithmetic }
            self.init(product % modulus.rawValue)
        }

        @inlinable
        init(fullWidth a: Ordinal, times b: Ordinal, modulo modulus: Cardinal) {
            let m = modulus.rawValue
            let product = (a.rawValue % m).multipliedFullWidth(by: b.rawValue % m)
            self.init(m.dividingFullWidth(product).remainder)
        }

        @inlinable
        init(inverting a: Ordinal, modulo modulus: Cardinal) {
            let m = Int(bitPattern: modulus)
            var oldR = Int(bitPattern: a)
            var r = m
            var oldS = 1
            var s = 0
            while r != 0 {
                let q = oldR / r
                (oldR, r) = (r, oldR - q * r)
                (oldS, s) = (s, oldS - q * s)
            }
            let result = oldS % m
            self.init(UInt(result < 0 ? result + m : result))
        }
    }
#endif
