#if Shape
    extension Algebra.Shape {
        public indirect enum Term: Equatable, Sendable {
            case identity
            case composition(Morphism, Morphism)
            case projection(Int)
            case pairing([Morphism])
            case injection(Int)
            case elimination([Morphism])
            case terminal
            case initial
            case evaluation
            case curry(Morphism)
            case uncurry(Morphism)
            case distribution
            case factorization
            case generator(Atom)
        }
    }
#endif
