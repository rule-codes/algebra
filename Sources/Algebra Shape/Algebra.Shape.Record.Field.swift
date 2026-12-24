#if Shape || Syntax
    extension Algebra.Shape.Record {
        public struct Field: Equatable, Sendable {
            public let name: String
            public let type: Algebra.Shape.Expression
            public init(_ name: String, _ type: Algebra.Shape.Expression) {
                self.name = name
                self.type = type
            }
        }
    }

    extension Algebra.Shape.Record.Field: Swift.Hashable {}
#endif
