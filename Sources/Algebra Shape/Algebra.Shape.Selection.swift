#if Shape
    extension Algebra.Shape {
        public struct Selection: Equatable, Sendable {
            public let record: Record
            public let indices: [Int]
            public let projection: Morphism
        }
    }
#endif
