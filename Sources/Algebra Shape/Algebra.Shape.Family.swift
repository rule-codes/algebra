#if Shape || Syntax
    extension Algebra.Shape {
        public struct Family: Equatable, Sendable {
            public let fibers: Record
            public init(_ fibers: Record) { self.fibers = fibers }
        }
    }

    extension Algebra.Shape.Family {
        public var sum: Algebra.Shape.Expression { fibers.alternatives }
        public var product: Algebra.Shape.Expression { fibers.expression }
        public func fiber(at index: String) throws(Algebra.Shape.Failure) -> Algebra.Shape.Expression {
            guard let field = fibers.fields.first(where: { $0.name == index }) else {
                throw Algebra.Shape.Failure("unknown family index")
            }
            return field.type
        }
    }

    extension Algebra.Shape.Family: Swift.Hashable {}
#endif
