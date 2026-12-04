#if Syntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        /// Whether a derivation needs the structure's synthesized memberwise initializer to rebuild it.
        public enum Initializer: Hashable, Sendable {
            /// The derivation calls the memberwise initializer with every stored property, so the structure must
            /// keep it: a custom initializer is a diagnostic.
            case required
            /// The derivation only reads the structure; any initializer will do.
            case waived
        }
    }
#endif
