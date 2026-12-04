#if Shape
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
            public var implementation: Record {
                get throws(Failure) {
                    try Record(
                        signature.operations.map { .init($0.name, $0.implementation) } + children.fields
                    )
                }
            }
            public func requests(children requests: Record) throws(Failure) -> Expression {
                try record(requesting: requests).alternatives
            }
            public func record(requesting requests: Record) throws(Failure) -> Record {
                guard requests.fields.map({ $0.name }) == children.fields.map({ $0.name }) else {
                    throw Failure("child requests must match the child coordinates in order")
                }
                return try Record(
                    signature.operations.map { .init($0.name, $0.input) } + requests.fields
                )
            }
            @available(*, deprecated, renamed: "record(requesting:)")
            public func requestRecord(children requests: Record) throws(Failure) -> Record {
                try record(requesting: requests)
            }
        }
    }
#endif
