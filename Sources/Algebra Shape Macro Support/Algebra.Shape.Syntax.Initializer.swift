#if Syntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public enum Initializer: Hashable, Sendable {
            case required
            case waived
        }
    }
#endif
