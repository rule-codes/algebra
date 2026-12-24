#if Shape || Syntax
    extension Algebra.Shape.Morphism {
        public indirect enum Term: Equatable, Sendable {
            case identity
            case composition(Algebra.Shape.Morphism, Algebra.Shape.Morphism)
            case projection(Int)
            case pairing([Algebra.Shape.Morphism])
            case injection(Int)
            case elimination([Algebra.Shape.Morphism])
            case terminal
            case initial
            case evaluation
            case curry(Algebra.Shape.Morphism)
            case uncurry(Algebra.Shape.Morphism)
            case distribution
            case factorization
            case generator(Algebra.Shape.Atom)
        }
    }

    extension Algebra.Shape.Morphism.Term: Swift.Hashable {}
#endif
