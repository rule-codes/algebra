#if Shape
    public import Algebra

    extension Algebra {
        public enum Shape {}
    }

    @available(*, deprecated, renamed: "Algebra.Shape")
    public typealias `Type` = Algebra.Shape
#endif
