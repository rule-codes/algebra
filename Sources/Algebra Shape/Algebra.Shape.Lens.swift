#if Shape
    extension Algebra.Shape {
        public struct Lens: Equatable, Sendable {
            public let get: Morphism
            public let put: Morphism

            public static func coordinate(
                _ label: String,
                in record: Record,
                replacingWith replacementType: Expression? = nil
            ) throws(Failure) -> Self {
                guard let index = record.fields.firstIndex(where: { $0.name == label }) else {
                    throw Failure("unknown lens coordinate")
                }
                let types = record.fields.map { $0.type }
                let domain = [record.expression, replacementType ?? types[index]]
                let old = try Morphism.projection(domain, at: 0)
                let replacement = try Morphism.projection(domain, at: 1)
                let fields = try types.indices.map { field throws(Failure) in
                    field == index ? replacement : try old.followed(by: .projection(types, at: Ordinal(UInt(field))))
                }
                return Self(
                    get: try .projection(types, at: Ordinal(UInt(index))),
                    put: try .pairing(from: .product(domain), fields)
                )
            }
        }
    }
#endif
