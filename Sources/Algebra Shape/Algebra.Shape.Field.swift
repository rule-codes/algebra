#if Shape
    extension Algebra.Shape {
        public struct Field: Equatable, Sendable {
            public let name: String
            public let type: Expression
            public init(_ name: String, _ type: Expression) {
                self.name = name
                self.type = type
            }
        }
    }
#endif
