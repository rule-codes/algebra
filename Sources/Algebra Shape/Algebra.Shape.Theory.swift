#if Shape || Syntax
    extension Algebra.Shape {
        public struct Theory: Equatable, Sendable {
            public let signature: Signature
            public let equations: [Equation]
            public init(signature: Signature, equations: [Equation]) {
                self.signature = signature
                self.equations = equations
            }
        }
    }

    extension Algebra.Shape.Theory: Swift.Hashable {}
#endif
