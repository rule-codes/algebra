#if Syntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax.Expression {
        public struct Coordinate {
            public let label: String?
            public let type: Algebra.Shape.Syntax.Expression
            public init(label: String?, type: Algebra.Shape.Syntax.Expression) {
                self.label = label
                self.type = type
            }
        }
    }

    extension Algebra.Shape.Syntax.Expression.Coordinate: Swift.Sendable {}

    extension Algebra.Shape.Syntax.Expression.Coordinate: Swift.Equatable {}
    extension Algebra.Shape.Syntax.Expression.Coordinate: Swift.Hashable {}
#endif
