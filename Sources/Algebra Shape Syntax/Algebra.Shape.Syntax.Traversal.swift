#if Syntax
    import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public enum Traversal {}
    }

    extension Algebra.Shape.Syntax.Traversal {
        public static func interpret<Output>(
            _ type: Algebra.Shape.Syntax.Expression,
            value: String,
            parameter: String,
            constant: (Algebra.Shape.Syntax.Expression, String) throws(Algebra.Shape.Failure) -> Output,
            transform: (String) throws(Algebra.Shape.Failure) -> Output,
            collection: (Bool, String, String, Output) throws(Algebra.Shape.Failure) -> Output,
            product: (Algebra.Shape.Syntax.Expression, [(String?, Output)], Int) throws(Algebra.Shape.Failure) -> Output
        ) throws(Algebra.Shape.Failure) -> Output {
            try walk(
                type,
                value: value,
                forward: [.init(parameter)],
                constant: constant,
                transform: { _, value throws(Algebra.Shape.Failure) in try transform(value) },
                collection: collection,
                product: product
            )
        }

        public static func interpret<Output>(
            _ type: Algebra.Shape.Syntax.Expression,
            value: String,
            parameters: Set<String>,
            constant: (Algebra.Shape.Syntax.Expression, String) throws(Algebra.Shape.Failure) -> Output,
            transform: (String, String) throws(Algebra.Shape.Failure) -> Output,
            collection: (Bool, String, String, Output) throws(Algebra.Shape.Failure) -> Output,
            product: (Algebra.Shape.Syntax.Expression, [(String?, Output)], Int) throws(Algebra.Shape.Failure) -> Output
        ) throws(Algebra.Shape.Failure) -> Output {
            try walk(
                type,
                value: value,
                forward: Set(parameters.lazy.map { .init($0) }),
                constant: constant,
                transform: transform,
                collection: collection,
                product: product
            )
        }

        private static func walk<Output>(
            _ type: Algebra.Shape.Syntax.Expression,
            value: String,
            forward: Set<Algebra.Shape.Variable>,
            constant: (Algebra.Shape.Syntax.Expression, String) throws(Algebra.Shape.Failure) -> Output,
            transform: (String, String) throws(Algebra.Shape.Failure) -> Output,
            collection: (Bool, String, String, Output) throws(Algebra.Shape.Failure) -> Output,
            product: (Algebra.Shape.Syntax.Expression, [(String?, Output)], Int) throws(Algebra.Shape.Failure) -> Output
        ) throws(Algebra.Shape.Failure) -> Output {
            guard type.algebra.isTraversable else {
                throw Algebra.Shape.Failure(
                    "structural traversal requires known, finite traversable positions"
                )
            }
            func emit(
                _ shape: Algebra.Shape.Syntax.Expression,
                _ value: String,
                _ depth: Int
            ) throws(Algebra.Shape.Failure) -> Output {
                let binding = "element\(depth)"
                switch shape {
                case .array(let element):
                    return try collection(false, value, binding, emit(element, binding, depth &+ 1))

                case .optional(let element):
                    return try collection(true, value, binding, emit(element, binding, depth &+ 1))

                case .tuple(let coordinates):
                    let parts = try coordinates.enumerated().map { index, coordinate throws(Algebra.Shape.Failure) in
                        (coordinate.label, try emit(coordinate.type, "(\(value)).\(index)", depth &+ 1))
                    }
                    return try product(shape, parts, depth)

                case .constant, .parameter, .arrow, .unsupported:
                    guard case .transform(let variable, _) = try Algebra.Shape.Mapping.derive(shape.algebra, forward: forward)
                    else { return try constant(shape, value) }
                    return try transform(variable.name, value)
                }
            }
            return try emit(type, value, 0)
        }
    }
#endif
