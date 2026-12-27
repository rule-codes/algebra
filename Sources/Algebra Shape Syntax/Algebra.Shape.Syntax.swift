#if Syntax
    package import SwiftSyntax
    package import Algebra_Shape

    extension Algebra.Shape {
        public enum Syntax {}
    }

    extension Algebra.Shape.Syntax {
        package static func parsed<Node: SyntaxProtocol & ExpressibleByStringLiteral>(
            _ source: String
        ) -> Node where Node.StringLiteralType == String {
            Node(stringLiteral: source)
        }
    }
#endif
