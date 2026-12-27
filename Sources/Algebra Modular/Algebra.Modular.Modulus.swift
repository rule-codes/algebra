#if Modular
    public import Algebra
    public import Cardinal
    public import Ordinal

    extension Algebra.Modular {

        public struct Modulus: Hashable, Comparable, Sendable {

            @usableFromInline
            let order: UInt

            @inlinable
            public init(_ cardinal: Cardinal) throws(Self.Error) {
                let order = cardinal.rawValue
                guard order > 0 else { throw .zero }
                self.order = order
            }

            @inlinable
            init(ofInhabited capacity: Cardinal) {
                self.order = Swift.max(capacity.rawValue, 1)
            }
        }
    }

    extension Algebra.Modular.Modulus {

        @inlinable
        public static func < (lhs: Self, rhs: Self) -> Bool {
            lhs.order < rhs.order
        }

        @inlinable
        public var cardinal: Cardinal { Cardinal(order) }

        @inlinable
        func remainder(of value: UInt) -> UInt { value % order }
    }

    extension Algebra.Modular.Modulus {

        @inlinable
        var isPrime: Bool {
            let n = order
            let witnesses: InlineArray<12, UInt> = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37]
            guard n >= 2 else { return false }
            for index in witnesses.indices where n.isMultiple(of: witnesses[index]) {
                return n == witnesses[index]
            }
            let twos = (n - 1).trailingZeroBitCount
            let odd = (n - 1) >> twos
            nextWitness: for index in witnesses.indices {
                var x = Ordinal(Ordinal(witnesses[index]), power: odd, modulo: self)
                if x.rawValue == 1 || x.rawValue == n - 1 { continue }
                for _ in stride(from: 1, to: twos, by: 1) {
                    x = Ordinal(x, times: x, modulo: self)
                    if x.rawValue == n - 1 { continue nextWitness }
                }
                return false
            }
            return true
        }
    }
#endif
