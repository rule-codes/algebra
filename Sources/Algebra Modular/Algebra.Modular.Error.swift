#if Modular
    public import Algebra
    public import Ordinal

    extension Algebra.Modular {

        public enum Error: Swift::Error, Hashable, Sendable {

            case bounds(Ordinal)

            case arithmetic
        }
    }
#endif
