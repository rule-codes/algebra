#if Shape || Syntax
    extension Algebra.Shape {
        public indirect enum Mapping: Equatable, Sendable {
            case identity
            case transform(Variable, Direction)
            case sum([Mapping])
            case product([Mapping])
            case list(Mapping)
            case exponential(domain: Mapping, codomain: Mapping)
        }
    }

    extension Algebra.Shape.Mapping {
        public static func derive(
            _ type: Algebra.Shape.Expression,
            forward: Set<Algebra.Shape.Variable>,
            backward: Set<Algebra.Shape.Variable> = [],
            direction: Direction = .forward
        ) throws(Algebra.Shape.Failure) -> Self {
            switch type {
            case .zero, .unit, .atom: return .identity

            case .variable(let variable):
                guard (direction == .forward ? forward : backward).contains(variable) else {
                    throw Algebra.Shape.Failure(
                        "parameter `\(variable.name)` occurs in the wrong variance position; supply a bidirectional mapping or an explicit implementation"
                    )
                }
                return .transform(variable, direction)

            case .sum(let types):
                return .sum(
                    try types.map { type throws(Algebra.Shape.Failure) in
                        try derive(type, forward: forward, backward: backward, direction: direction)
                    }
                )

            case .product(let types):
                return .product(
                    try types.map { type throws(Algebra.Shape.Failure) in
                        try derive(type, forward: forward, backward: backward, direction: direction)
                    }
                )

            case .list(let type):
                return .list(
                    try derive(type, forward: forward, backward: backward, direction: direction)
                )

            case .exponential(let domain, let codomain):
                return .exponential(
                    domain: try derive(
                        domain,
                        forward: forward,
                        backward: backward,
                        direction: direction == .forward ? .backward : .forward
                    ),
                    codomain: try derive(
                        codomain,
                        forward: forward,
                        backward: backward,
                        direction: direction
                    )
                )

            case .effect, .opaque:
                guard !type.variables.isEmpty else { return .identity }
                throw Algebra.Shape.Failure("mapping this constructor requires an explicit functor action")
            }
        }
    }

    extension Algebra.Shape.Mapping: Swift.Hashable {}
#endif
