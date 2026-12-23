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

        @Test(arguments: [
            ("struct S {}", "public extension Int {}", "public"),
            ("struct S {}", "private extension Int {}", "fileprivate"),
            ("internal struct S {}", "public extension Int {}", nil),
            ("package struct S {}", "public extension Int {}", "package"),
            ("struct S {}", "public struct Outer {}", nil),
        ])
        func `a declaration without access takes that of its extension`(
            _ source: String,
            _ enclosing: String,
            _ expected: String?
        ) throws {
            let declaration = try #require(
                Parser.parse(source: source).statements.first?.item.as(StructDeclSyntax.self)
            )
            let context = try #require(Parser.parse(source: enclosing).statements.first?.item.as(DeclSyntax.self))
            let modifier = Algebra.Shape.Syntax.Access.modifier(of: declaration, lexicalContext: [Syntax(context)])

            #expect(modifier?.name.text == expected)
        }
    }
#endif
