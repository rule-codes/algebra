#if Syntax
    import Algebra_Shape_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Algebra_Monoid_Macro_Plugin

    enum `Derivation Tests` {}

    extension `Derivation Tests` {
        @Suite struct `The Monoid macro derives a product monoid on a plain struct` {}
    }

    extension `Derivation Tests`.`The Monoid macro derives a product monoid on a plain struct` {

        static func declaration(_ source: String) -> (any DeclGroupSyntax)? {
            Parser.parse(source: source).statements.first?.item.asProtocol((any DeclGroupSyntax).self)
        }

        static func members(_ source: String) throws(Algebra.Shape.Failure) -> String? {
            guard let declaration = declaration(source) else { return nil }
            return try Derivation.members(of: declaration).map(\.description).joined()
        }

        @Test
        func `The derived monoid combines field by field in declaration order`() throws {
            let members = try #require(try Self.members("struct Totals { let count: Int; var label: String }"))
            #expect(members.contains("static func monoid(count: Algebra::Algebra.Monoid<Int>, label: Algebra::Algebra.Monoid<String>)"))
            #expect(members.contains("Self(count: count.identity, label: label.identity)"))
            #expect(
                members.contains(
                    "Self(count: count.combining(lhs.count, rhs.count), label: label.combining(lhs.label, rhs.label))"
                )
            )
        }

        @Test
        func `A public struct's monoid is public whatever its fields' types, which the macro cannot see`() throws {
            let members = try #require(try Self.members("public struct Totals { let count: Hidden }"))
            #expect(members.hasPrefix("public static func monoid(count: Algebra::Algebra.Monoid<Hidden>)"))
        }

        @Test
        func `Static and computed properties are not fields`() throws {
            let members = try #require(
                try Self.members(
                    "struct Totals { static let shared: Int = 0; var doubled: Int { count * 2 }; let count: Int }"
                )
            )
            #expect(members.contains("static func monoid(count: Algebra::Algebra.Monoid<Int>)"))
        }

        @Test(arguments: [
            "enum Totals { case count(Int) }",
            "struct Totals: ~Copyable { let count: Int }",
            "struct Totals { let count: Int; init() { count = 0 } }",
            "struct Totals { lazy var count: Int = 0 }",
            "struct Totals { var count: Int { didSet {} } }",
            "struct Totals { var count = 0 }",
            "struct Totals { let (count, total): (Int, Int) }",
            "struct Totals { let count: Int = 0 }",
        ])
        func `The macro rejects what has no memberwise product`(_ source: String) throws {
            #expect(throws: Algebra.Shape.Failure.self) { try Self.members(source) }
        }

        @Test(arguments: [
            ("public struct Totals { let count: Int }", "public static func monoid"),
            ("package struct Totals { let count: Int }", "package static func monoid"),
            ("struct Totals { let count: Int }", "static func monoid"),
        ])
        func `The derived monoid is public or package when the struct is, and internal otherwise`(
            _ source: String,
            _ prefix: String
        ) throws {
            #expect(try Self.members(source)?.hasPrefix(prefix) == true)
        }
    }
#endif
