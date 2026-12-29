#if Shape || Syntax
    extension Algebra.Shape {
        public struct Record: Equatable, Sendable {
            public let fields: [Field]
            public init(_ fields: [Field]) throws(Failure) {
                for index in fields.indices where fields[..<index].contains(where: { $0.name == fields[index].name }) {
                    throw Failure("record labels must be unique")
                }
                self.fields = fields
            }
        }
    }

    extension Algebra.Shape.Record {
        public func eliminator(returning result: Algebra.Shape.Expression) -> Algebra.Shape.Expression {
            .product(fields.map { .exponential(domain: $0.type, codomain: result) })
        }
        public var transformations: Algebra.Shape.Expression {
            .sum(fields.map { .exponential(domain: $0.type, codomain: $0.type) })
        }
        public var indices: Algebra.Shape.Expression { .sum(fields.map { _ in .unit }) }
        public func context(at label: String) throws(Algebra.Shape.Failure) -> Algebra.Shape.Record.Selection { try excluding([label]) }
    }
    extension Algebra.Shape.Record {
        public var expression: Algebra.Shape.Expression { .product(fields.map { $0.type }) }
        public var alternatives: Algebra.Shape.Expression { .sum(fields.map { $0.type }) }
        public var partial: Algebra.Shape.Expression { .product(fields.map { .optional($0.type) }) }
        public var optional: Algebra.Shape.Expression { .optional(expression) }
        public var endomorphism: Algebra.Shape.Expression {
            .exponential(domain: expression, codomain: expression)
        }

        public func selecting(_ labels: [String]) throws(Algebra.Shape.Failure) -> Selection {
            guard Set(labels).count == labels.count else {
                throw Algebra.Shape.Failure("a field selection cannot repeat labels")
            }
            var coordinates = [String: (offset: Int, element: Field)](minimumCapacity: fields.count)
            for coordinate in fields.enumerated() {
                coordinates[coordinate.element.name] = coordinate
            }
            let selected = try labels.map { label throws(Algebra.Shape.Failure) in
                guard let coordinate = coordinates[label] else {
                    throw Algebra.Shape.Failure("unknown coordinate `\(label)`")
                }
                return coordinate
            }
            let types = fields.map { $0.type }
            let maps = try selected.map { coordinate throws(Algebra.Shape.Failure) in
                try Algebra.Shape.Morphism.projection(types, index: coordinate.offset)
            }
            return Selection(
                record: try Algebra.Shape.Record(selected.map { $0.element }),
                indices: selected.map { $0.offset },
                projection: try .pairing(from: expression, maps)
            )
        }
        public func excluding(_ labels: [String]) throws(Algebra.Shape.Failure) -> Selection {
            _ = try selecting(labels)
            return try selecting(fields.map { $0.name }.filter { !labels.contains($0) })
        }

        public func selections(limit: Cardinal = 4096) throws(Algebra.Shape.Failure) -> [Selection] {
            let limit = Int(clamping: limit)
            guard limit > 0 else { throw Algebra.Shape.Failure("selection limit must be positive") }
            var labels: [[String]] = [[]]
            for field in fields {
                guard labels.count <= limit / 2 else {
                    throw Algebra.Shape.Failure("the subproduct family exceeds the requested limit")
                }
                labels += labels.map { $0 + [field.name] }
            }
            return try labels.map { labels throws(Algebra.Shape.Failure) in try selecting(labels) }
        }
    }

    extension Algebra.Shape.Record: Swift.Hashable {}
#endif
