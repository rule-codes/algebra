#if Syntax
    import Algebra_Shape_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    @Suite
    struct `Algebra.Shape.Syntax.Access Tests` {
        @Test(arguments: [
            ("public struct S {}", "public"),
            ("package struct S {}", "package"),
            ("fileprivate struct S {}", "fileprivate"),
            ("private struct S {}", "fileprivate"),
            ("internal struct S {}", nil),
            ("struct S {}", nil),
        ])
        func `a generated declaration states the access of its source`(_ source: String, _ expected: String?) throws {
            let file = Parser.parse(source: source)
            let declaration = try #require(file.statements.first?.item.as(StructDeclSyntax.self))
            #expect(Algebra.Shape.Syntax.Access.modifier(of: declaration)?.name.text == expected)
        }
    }
#endif
