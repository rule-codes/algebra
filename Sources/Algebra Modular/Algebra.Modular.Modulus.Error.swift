#if Modular
    public import Algebra

    extension Algebra.Modular.Modulus {

        public enum Error: Swift::Error, Hashable {

            case zero
        }
    }
#endif
