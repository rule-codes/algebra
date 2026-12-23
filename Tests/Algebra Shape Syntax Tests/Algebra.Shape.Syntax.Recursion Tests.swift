#if Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing
    import Algebra_Shape_Syntax

    @Suite struct `Algebra.Shape.Syntax.Recursion Tests` {
        typealias Recursion = Algebra.Shape.Syntax.Recursion

        static func elements(_ source: String) throws -> [EnumCaseElementSyntax] {
            Recursion.elements(of: try #require(Parser.parse(source: source).statements.first?.item.as(EnumDeclSyntax.self)))
        }

        @Test
        func `an argument label loses the backticks a keyword does not need`() throws {
            let element = try #require(try Self.elements("enum T { case s(`var`: Int, `Self`: Int, `inout`: Int, `_`: Int, `a b`: Int) }").first)
            #expect(
                Recursion.arguments(of: Recursion.parameters(of: element))
                    == "var: value0, Self: value1, `inout`: value2, `_`: value3, `a b`: value4"
            )
        }

        @Test
        func `availability says which cases can be made and when`() throws {
            let elements = try Self.elements(
                """
                enum T {
                    case plain
                    @available(*, unavailable) case gone
                    @available(*, deprecated) case old
                    @available(macOS 99, iOS 98, *) case short
                    @available(macOS, introduced: 99) @available(swift, introduced: 1) case long
                }
                """
            )
            #expect(elements.map(Recursion.isUnavailable) == [false, true, false, false, false])
            #expect(elements.map(Recursion.conditions) == [[], [], [], ["#available(macOS 99, iOS 98, *)"], ["#available(macOS 99, *)"]])
        }
    }
#endif
