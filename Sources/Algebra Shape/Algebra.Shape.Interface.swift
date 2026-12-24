#if Shape || Syntax
    extension Algebra.Shape {
        public struct Interface: Equatable, Sendable {
            public let signature: Signature
            public let children: Record
            public init(signature: Signature, children: Record) throws(Failure) {
                guard
                    Set(signature.operations.map { $0.name }).isDisjoint(with: children.fields.map { $0.name })
                else {
                    throw Failure("operations and child coordinates must have distinct identities")
                }
                self.signature = signature
                self.children = children
            }
        }
    }

    extension Algebra.Shape.Interface {
        public var implementation: Algebra.Shape.Record {
            get throws(Algebra.Shape.Failure) {
                try Algebra.Shape.Record(
                    signature.operations.map { .init($0.name, $0.implementation) } + children.fields
                )
            }
        }
        public func requests(children requests: Algebra.Shape.Record) throws(Algebra.Shape.Failure) -> Algebra.Shape.Expression {
            try record(requesting: requests).alternatives
        }
        public func record(requesting requests: Algebra.Shape.Record) throws(Algebra.Shape.Failure) -> Algebra.Shape.Record {
            guard requests.fields.map({ $0.name }) == children.fields.map({ $0.name }) else {
                throw Algebra.Shape.Failure("child requests must match the child coordinates in order")
            }
            return try Algebra.Shape.Record(
                signature.operations.map { .init($0.name, $0.input) } + requests.fields
            )
        }
    }

    extension Algebra.Shape.Interface: Swift.Hashable {}
#endif
