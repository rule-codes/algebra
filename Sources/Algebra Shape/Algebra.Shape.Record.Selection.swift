#if Shape || Syntax
    extension Algebra.Shape.Record {
        public struct Selection: Equatable, Sendable {
            public let record: Algebra.Shape.Record
            public let indices: [Int]
            public let projection: Algebra.Shape.Morphism
        }
    }

    extension Algebra.Shape.Record.Selection: Swift.Hashable {}
#endif
