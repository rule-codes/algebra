#if Modular
    public import Cardinal
    public import Ordinal

    extension Cardinal {

        @inlinable
        var isPrime: Bool {
            let n = rawValue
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
                for _ in 1..<twos {
                    x = Ordinal(x, times: x, modulo: self)
                    if x.rawValue == n - 1 { continue nextWitness }
                }
                return false
            }
            return true
        }
    }
#endif
