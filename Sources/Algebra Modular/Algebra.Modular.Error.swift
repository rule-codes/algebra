#if Modular
    public import Algebra
    public import Ordinal

    extension Algebra.Modular {

        public enum Error: Swift::Error, Hashable {

            case bounds(Ordinal)
        }
    }
#endif
