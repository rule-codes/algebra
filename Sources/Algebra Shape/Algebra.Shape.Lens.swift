#if Shape || Syntax
    extension Algebra.Shape {
        public struct Lens: Equatable, Sendable {
            public let get: Morphism
            public let put: Morphism
        }
    }

    extension Algebra.Shape.Lens {
        public static func coordinate(
            _ label: String,
            in record: Algebra.Shape.Record,
            replacingWith replacementType: Algebra.Shape.Expression? = nil
        ) throws(Algebra.Shape.Failure) -> Self {
            guard let index = record.fields.firstIndex(where: { $0.name == label }) else {
                throw Algebra.Shape.Failure("unknown lens coordinate")
            }
            let types = record.fields.map { $0.type }
            let domain = [record.expression, replacementType ?? types[index]]
            let old = try Algebra.Shape.Morphism.projection(domain, at: 0)
            let replacement = try Algebra.Shape.Morphism.projection(domain, at: 1)
            let fields = try types.indices.map { field throws(Algebra.Shape.Failure) in
                field == index ? replacement : try old.followed(by: .projection(types, at: Ordinal(UInt(field))))
            }
            return Self(
                get: try .projection(types, at: Ordinal(UInt(index))),
                put: try .pairing(from: .product(domain), fields)
            )
        }
    }

    extension Algebra.Shape.Lens: Swift.Hashable {}
#endif
