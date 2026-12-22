#if Modular
    public import Algebra

    extension Algebra {

        public typealias Z<let n: Int> = Algebra.Modular.Element<Residue<n>>
    }
#endif
