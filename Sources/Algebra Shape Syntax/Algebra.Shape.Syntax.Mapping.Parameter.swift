#if Syntax
    extension Algebra.Shape.Syntax.Mapping {
        public struct Parameter {
            public let target: String
            public let forward: String?
            public let backward: String?
            public init(_ target: String, forward: String? = nil, backward: String? = nil) {
                self.target = target
                self.forward = forward
                self.backward = backward
            }
        }
    }

    extension Algebra.Shape.Syntax.Mapping.Parameter: Swift.Sendable {}
    extension Algebra.Shape.Syntax.Mapping.Parameter: Swift.Equatable {}
    extension Algebra.Shape.Syntax.Mapping.Parameter: Swift.Hashable {}
#endif
