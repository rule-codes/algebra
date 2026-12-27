#if Shape || Syntax
    import Standard_Library_Extensions

    extension Algebra.Shape {
        public indirect enum Value: Equatable, Sendable {
            case unit
            case atom(Atom, Int)
            case variable(Variable, Int)
            case product([Value])
            case sum(Int, Value)
            case list([Value])
        }
    }

    extension Algebra.Shape.Value {
        public func inhabits(_ expression: Algebra.Shape.Expression) -> Bool {
            switch (self, expression) {
            case (.unit, .unit): return true
            case (.atom(let a, _), .atom(let b)): return a == b
            case (.variable(let a, _), .variable(let b)): return a == b

            case (.product(let values), .product(let types)):
                return values.count == types.count
                    && zip(values, types).allSatisfy { $0.inhabits($1) }

            case (.sum(let index, let value), .sum(let types)):
                return types.element(at: index).map(value.inhabits) == true

            case (.list(let values), .list(let type)):
                return values.allSatisfy { $0.inhabits(type) }

            default: return false
            }
        }
    }

    extension Algebra.Shape.Value: Swift.Hashable {}
#endif
