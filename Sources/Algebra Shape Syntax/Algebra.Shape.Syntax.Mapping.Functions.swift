#if Syntax
    import Algebra_Shape

    extension Algebra.Shape.Syntax.Mapping {
        struct Functions {
            let forward: [String: String]
            let backward: [String: String]
            let forwardVariables: Set<Algebra.Shape.Variable>
            let backwardVariables: Set<Algebra.Shape.Variable>
            private var taken: Set<String>?

            init(_ forward: [String: String], _ backward: [String: String]) {
                self.forward = forward
                self.backward = backward
                forwardVariables = Set(forward.keys.map(Algebra.Shape.Variable.init))
                backwardVariables = Set(backward.keys.map(Algebra.Shape.Variable.init))
            }
        }
    }

    extension Algebra.Shape.Syntax.Mapping.Functions {
        mutating func names() -> Set<String> {
            if let taken { return taken }
            let names = Set(forward.values).union(backward.values)
            taken = names
            return names
        }
    }
#endif
