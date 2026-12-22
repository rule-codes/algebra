#if Shape || Syntax
    public import Algebra

    extension Algebra.Shape {
        public struct Atom: Hashable, Sendable {
            public let scope: [String]
            public let name: String
            public init(_ name: String, scope: [String] = []) {
                self.name = name
                self.scope = scope
            }
        }
    }
#endif
