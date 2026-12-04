#if Syntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax.Interpretation {
        public indirect enum Product {
            case value(String)
            case product([Self])
        }
    }

    extension Algebra.Shape.Syntax.Interpretation.Product {

        public var expression: String {
            switch self {
            case .value(let value): return value

            case .product(let fields):
                return fields.count == 1
                    ? fields[0].expression
                    : "(" + fields.map(\.expression).joined(separator: ", ") + ")"
            }
        }

        public func applying(_ map: Algebra.Shape.Morphism) throws(Algebra.Shape.Failure) -> Self {
            switch map.term {
            case .identity: return self
            case .composition(let first, let second): return try applying(first).applying(second)

            case .projection(let index):
                guard case .product(let fields) = self, case .product(let factors) = map.domain,
                    fields.count == factors.count, fields.indices.contains(index)
                else {
                    throw Algebra.Shape.Failure("product representation does not match projection")
                }
                return fields[index]

            case .pairing(let maps): return .product(try maps.map { (map) throws(Algebra.Shape.Failure) in try applying(map) })
            case .terminal: return .product([])
            default: throw Algebra.Shape.Failure("this interpretation requires a cartesian map")
            }
        }
    }

    extension Algebra.Shape.Syntax.Record {
        public func projecting(_ value: String) -> Algebra.Shape.Syntax.Interpretation.Product {
            .product(fields.map { .value("\(value).\($0.name)") })
        }

        public func constructing(
            _ name: String,
            from value: Algebra.Shape.Syntax.Interpretation.Product
        ) throws(Algebra.Shape.Failure) -> String {
            guard case .product(let components) = value, components.count == fields.count else {
                throw Algebra.Shape.Failure("record construction requires one value per field")
            }
            return name + "("
                + zip(fields, components).map { field, component in
                    (field.label == "_" ? "" : "\(field.label): ") + component.expression
                }.joined(separator: ", ") + ")"
        }
    }
#endif
