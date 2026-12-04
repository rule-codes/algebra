#if Syntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        /// Which initializer a structure must keep for a derivation to rebuild it.
        public enum Initializer: Hashable, Sendable {
            /// Any initializer: the structure is only read.
            case any
            /// The synthesized memberwise initializer: the derivation calls it with every stored property.
            case memberwise
        }
    }
#endif
