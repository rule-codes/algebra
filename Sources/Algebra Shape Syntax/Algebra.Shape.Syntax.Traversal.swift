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
            let plan = try Algebra.Shape.Mapping.derive(type.algebra, forward: forward)
            func emit(
                _ plan: Algebra.Shape.Mapping,
                _ shape: Algebra.Shape.Syntax.Expression,
                _ value: String,
                _ depth: Int
            ) throws(Algebra.Shape.Failure) -> Output {
                switch (plan, shape) {
                case (.identity, _): return try constant(shape, value)
                case (.transform(let variable, _), _): return try transform(variable.name, value)

                case (.list(let child), .array(let element)):
                    let binding = "element\(depth)"
                    return try collection(
                        false,
                        value,
                        binding,
                        emit(child, element, binding, depth + 1)
                    )

                case (.sum(let children), .optional(let element)):
                    guard children.count == 2 else {
                        throw Algebra.Shape.Failure("invalid optional traversal")
                    }
                    let binding = "element\(depth)"
                    return try collection(
                        true,
                        value,
                        binding,
                        emit(children[1], element, binding, depth + 1)
                    )

                case (.product(let children), .tuple(let coordinates)):
                    guard children.count == coordinates.count else {
                        throw Algebra.Shape.Failure("invalid product traversal")
                    }
                    let parts = try coordinates.enumerated().map { index, coordinate throws(Algebra.Shape.Failure) in
                        (
                            coordinate.label,
                            try emit(
                                children[index],
                                coordinate.type,
                                "(\(value)).\(index)",
                                depth + 1
                            )
                        )
                    }
                    return try product(shape, parts, depth)

                default: throw Algebra.Shape.Failure("Swift representation does not match traversal plan")
                }
            }
            return try emit(plan, type, value, 0)
        }
    }
#endif
