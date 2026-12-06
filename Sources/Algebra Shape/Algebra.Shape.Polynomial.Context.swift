#if Shape
    extension Algebra.Shape.Polynomial {
        public struct Context: Hashable, Sendable {
            public let alternative: Int
            public let position: Int
            public let remainder: [Algebra.Shape.Polynomial]
        }
    }
#endif
