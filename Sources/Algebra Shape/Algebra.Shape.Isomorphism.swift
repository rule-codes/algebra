#if Shape
    extension Algebra.Shape {
        public struct Isomorphism: Equatable, Sendable {
            public let forward: Morphism
            public let backward: Morphism
            public static func distribution(
                _ factor: Expression,
                over alternatives: [Expression]
            ) -> Self {
                Self(
                    forward: .distribution(factor, over: alternatives),
                    backward: .factorization(factor, from: alternatives)
                )
            }
            public static func unit(_ value: Expression) throws(Failure) -> Self {
                Self(
                    forward: try .projection([.unit, value], at: 1 as Ordinal),
                    backward: try .pairing(from: value, [.terminal(from: value), .identity(value)])
                )
            }
            @available(*, deprecated, renamed: "unit(_:)")
            public static func productUnit(_ value: Expression) throws(Failure) -> Self { try unit(value) }
            public static func zero(_ value: Expression) throws(Failure) -> Self {
                Self(
                    forward: try .elimination(to: value, [.initial(to: value), .identity(value)]),
                    backward: try .injection([.zero, value], at: 1 as Ordinal)
                )
            }
            @available(*, deprecated, renamed: "zero(_:)")
            public static func sumZero(_ value: Expression) throws(Failure) -> Self { try zero(value) }
            public static func permutation(of record: Record, order: [String]) throws(Failure) -> Self {
                guard order.count == record.fields.count else {
                    throw Failure("a permutation must include every coordinate")
                }
                let selected = try record.selecting(order)
                let inverse = try selected.record.selecting(record.fields.map { $0.name })
                return Self(forward: selected.projection, backward: inverse.projection)
            }
        }
    }
#endif
