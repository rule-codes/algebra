#if Shape
    extension Algebra.Shape {
        public struct Record: Equatable, Sendable {
            public let fields: [Field]
            public init(_ fields: [Field]) throws(Failure) {
                guard Set(fields.map { $0.name }).count == fields.count else {
                    throw Failure("record labels must be unique")
                }
                self.fields = fields
            }
            public var expression: Expression { .product(fields.map { $0.type }) }
            public var alternatives: Expression { .sum(fields.map { $0.type }) }
            public var partial: Expression { .product(fields.map { .optional($0.type) }) }
            public var optional: Expression { .optional(expression) }
            public var endomorphism: Expression {
                .exponential(domain: expression, codomain: expression)
            }

            public func selecting(_ labels: [String]) throws(Failure) -> Selection {
                guard Set(labels).count == labels.count else {
                    throw Failure("a field selection cannot repeat labels")
                }
                let indices = try labels.map { (label) throws(Failure) in
                    guard let index = fields.firstIndex(where: { $0.name == label }) else {
                        throw Failure("unknown coordinate `\(label)`")
                    }
                    return index
                }
                let maps = try indices.map { (index) throws(Failure) in
                    try Morphism.projection(fields.map { $0.type }, at: Ordinal(UInt(index)))
                }
                return Selection(
                    record: try Record(indices.map { fields[$0] }),
                    indices: indices,
                    projection: try .pairing(from: expression, maps)
                )
            }
            public func excluding(_ labels: [String]) throws(Failure) -> Selection {
                _ = try selecting(labels)
                return try selecting(fields.map { $0.name }.filter { !labels.contains($0) })
            }

            public func selections(limit: Cardinal = 4096) throws(Failure) -> [Selection] {
                let limit = Int(clamping: limit)
                guard limit > 0 else { throw Failure("selection limit must be positive") }
                var labels: [[String]] = [[]]
                for field in fields {
                    guard labels.count <= limit / 2 else {
                        throw Failure("the subproduct family exceeds the requested limit")
                    }
                    labels += labels.map { $0 + [field.name] }
                }
                return try labels.map { (labels) throws(Failure) in try selecting(labels) }
            }
            @available(*, deprecated, message: "rewrite: selections(limit: try Cardinal($0))")
            @_disfavoredOverload
            public func selections(limit: Int) throws(Failure) -> [Selection] {
                guard limit > 0 else { throw Failure("selection limit must be positive") }
                return try selections(limit: Cardinal(UInt(limit)))
            }
        }
    }
#endif
