#if Modular
    public import Algebra
    public import Ordinal
    public import Tagged

    extension Algebra {

        public typealias Z<let n: Int> = Tagged<Residue<n>, Ordinal>
    }
#endif
