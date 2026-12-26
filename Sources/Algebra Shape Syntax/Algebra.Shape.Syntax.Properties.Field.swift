#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax.Properties {
        public struct Field {
            public let declaration: VariableDeclSyntax
            public let binding: PatternBindingSyntax
            public let name: String
            public let type: TypeSyntax
        }
    }

    extension Algebra.Shape.Syntax.Properties.Field {
        public var isMutable: Bool { declaration.bindingSpecifier.tokenKind == .keyword(.var) }
        public var initial: ExprSyntax? { binding.initializer?.value }
    }

    extension Algebra.Shape.Syntax.Properties.Field: Swift.Sendable {}

    extension Algebra.Shape.Syntax.Properties.Field: Swift.Equatable {}
    extension Algebra.Shape.Syntax.Properties.Field: Swift.Hashable {}
#endif
