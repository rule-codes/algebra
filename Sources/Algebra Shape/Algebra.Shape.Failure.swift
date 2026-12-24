#if Shape || Syntax
    public import Algebra

    extension Algebra.Shape {
        public struct Failure: Swift.Error, Equatable, CustomStringConvertible {
            public let description: String
            public init(_ description: String) { self.description = description }
        }
    }

    extension Algebra.Shape.Failure: Swift.Hashable {}
#endif
