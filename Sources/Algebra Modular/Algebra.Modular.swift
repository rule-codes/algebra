#if Modular
    public import Algebra
    public import Cardinal
    public import Ordinal

    extension Algebra {

        public enum Modular {}
    }

    extension Algebra.Modular {

        @inlinable
        public static func add(_ a: Ordinal, _ b: Ordinal, modulus: Modulus) -> Ordinal {
            Ordinal(a, plus: b, modulo: modulus)
        }
    }

    extension Algebra.Modular {

        @inlinable
        public static func negate(_ a: Ordinal, modulus: Modulus) -> Ordinal {
            Ordinal(negating: a, modulo: modulus)
        }
    }

    extension Algebra.Modular {

        @inlinable
        public static func predecessor(_ a: Ordinal, modulus: Modulus) -> Ordinal {
            subtract(a, Ordinal(Cardinal.one), modulus: modulus)
        }
    }

    extension Algebra.Modular {

        @inlinable
        public static func reduce(_ a: Ordinal, modulus: Modulus) -> Ordinal {
            Ordinal(a, modulo: modulus)
        }
    }

    extension Algebra.Modular {

        @inlinable
        public static func subtract(_ a: Ordinal, _ b: Ordinal, modulus: Modulus) -> Ordinal {
            Ordinal(a, minus: b, modulo: modulus)
        }
    }

    extension Algebra.Modular {

        @inlinable
        public static func successor(_ a: Ordinal, modulus: Modulus) -> Ordinal {
            add(a, Ordinal(Cardinal.one), modulus: modulus)
        }
    }
#endif
