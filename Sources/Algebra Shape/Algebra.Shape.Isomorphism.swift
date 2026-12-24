#if Shape || Syntax
    extension Algebra.Shape {
        public struct Isomorphism: Equatable, Sendable {
            public let forward: Morphism
            public let backward: Morphism
        }
    }

    extension Algebra.Shape.Isomorphism {
        public static func distribution(
            _ factor: Algebra.Shape.Expression,
            over alternatives: [Algebra.Shape.Expression]
        ) -> Self {
            Self(
                forward: .distribution(factor, over: alternatives),
                backward: .factorization(factor, from: alternatives)
            )
        }
        public static func unit(_ value: Algebra.Shape.Expression) throws(Algebra.Shape.Failure) -> Self {
            Self(
                forward: try .projection([.unit, value], at: 1 as Ordinal),
                backward: try .pairing(from: value, [.terminal(from: value), .identity(value)])
            )
        }
        public static func zero(_ value: Algebra.Shape.Expression) throws(Algebra.Shape.Failure) -> Self {
            Self(
                forward: try .elimination(to: value, [.initial(to: value), .identity(value)]),
                backward: try .injection([.zero, value], at: 1 as Ordinal)
            )
        }
        public static func permutation(of record: Algebra.Shape.Record, order: [String]) throws(Algebra.Shape.Failure) -> Self {
            guard order.count == record.fields.count else {
                throw Algebra.Shape.Failure("a permutation must include every coordinate")
            }
            let selected = try record.selecting(order)
            let inverse = try selected.record.selecting(record.fields.map { $0.name })
            return Self(forward: selected.projection, backward: inverse.projection)
        }
    }

    extension Algebra.Shape.Isomorphism: Swift.Hashable {}
#endif
