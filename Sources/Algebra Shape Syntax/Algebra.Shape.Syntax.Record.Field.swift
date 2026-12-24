#if Syntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax.Record {
        public struct Field {
            public let name: String
            public let type: String
            public let label: String
            public let binding: String
            public let argument: String
            public let initial: String?
            public let mutable: Bool
            public let access: String?
            public init(
                _ name: String,
                type: String,
                label: String? = nil,
                binding: String? = nil,
                argument: String? = nil,
                initial: String? = nil,
                mutable: Bool = true,
                access: String? = nil
            ) {
                self.name = name
                self.type = type
                self.label = label ?? name
                self.binding = binding ?? name
                self.argument = argument ?? type
                self.initial = initial
                self.mutable = mutable
                self.access = access
            }
        }
    }

    extension Algebra.Shape.Syntax.Record.Field {
        var isSettled: Bool { !mutable && initial != nil }
    }

    extension Algebra.Shape.Syntax.Record.Field: Swift.Sendable {}
    extension Algebra.Shape.Syntax.Record.Field: Swift.Equatable {}
    extension Algebra.Shape.Syntax.Record.Field: Swift.Hashable {}
#endif
