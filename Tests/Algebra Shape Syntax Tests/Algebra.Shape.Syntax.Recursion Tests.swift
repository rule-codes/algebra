#if Syntax
    import SwiftParser
    import SwiftSyntax
    import SwiftSyntaxBuilder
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
            #expect(
                elements.map(Recursion.introductions)
                    == [[], [], [], ["@available(macOS 99, iOS 98, *)"], ["@available(macOS, introduced: 99)"]]
            )
        }

        @Test
        func `a condition is read past the other arguments, and needs an introduced version`() throws {
            let elements = try Self.elements(
                """
                enum T {
                    @available(iOS, deprecated: 9, introduced: 8) case kept
                    @available(iOS, unavailable) case none
                    @objc case other
                }
                """
            )
            #expect(elements.map(Recursion.conditions) == [["#available(iOS 8, *)"], [], []])
        }

        @Test
        func `a case without its declaration has no availability`() {
            #expect(!Recursion.isUnavailable(EnumCaseElementSyntax(name: "alone")))
        }

        @Test
        func `cases are found in an if inside an if, and an empty if holds none`() throws {
            func hasCases(_ members: String) throws -> Bool {
                let file = Parser.parse(source: "enum T {\n\(members)\n}")
                return Recursion.hasConditionalCases(try #require(file.statements.first?.item.as(EnumDeclSyntax.self)))
            }
            #expect(try hasCases("#if A\n#if B\ncase a\n#endif\n#endif"))
            #expect(try !hasCases("#if A\n#endif"))
            #expect(try !hasCases("#if A\nvar a: Int { 1 }\n#endif"))
        }

        @Test
        func `the scope of an enum is read from the extension that holds it, and an unnamed one adds nothing`() throws {
            func declaration(_ source: String) throws -> DeclSyntax {
                try #require(Parser.parse(source: source).statements.first?.item.as(DeclSyntax.self))
            }
            let enumeration = try #require(try declaration("indirect enum T { case a(NS.Inner.T) }").as(EnumDeclSyntax.self))
            let scope = SwiftSyntax.Syntax(try declaration("extension NS.Inner {}"))
            #expect(throws: Algebra.Shape.Failure.self) { try Recursion.validate(enumeration, in: [scope]) }
            let other = SwiftSyntax.Syntax(try declaration("extension Other {}"))
            #expect(throws: Never.self) { try Recursion.validate(enumeration, in: [other]) }
            let unnamed = SwiftSyntax.Syntax(ExprSyntax("{ }"))
            #expect(throws: Algebra.Shape.Failure.self) { try Recursion.validate(enumeration, in: [unnamed, scope]) }
            let array = SwiftSyntax.Syntax(try declaration("extension [Int] {}"))
            #expect(throws: Never.self) { try Recursion.validate(enumeration, in: [array]) }
        }

        @Test
        func `a circle that an enum only leads into is found, and a chain is none`() throws {
            func validate(_ members: String) throws {
                let file = Parser.parse(source: "enum N { \(members) }")
                try Recursion.validate(namespace: try #require(file.statements.first?.item.as(EnumDeclSyntax.self)))
            }
            #expect(throws: Algebra.Shape.Failure.self) {
                try validate("enum A { case b(B) }; enum B { case c(C) }; enum C { case b(B) }")
            }
            #expect(throws: Never.self) { try validate("enum A { case b(B) }; enum B { case c(C) }; enum C { case end }") }
        }

        @Test
        func `an enum that recurses inside another type has no polynomial`() throws {
            let file = Parser.parse(source: "indirect enum T { case node([T]) }")
            let enumeration = try #require(file.statements.first?.item.as(EnumDeclSyntax.self))
            #expect(throws: Algebra.Shape.Failure.self) {
                try Recursion.polynomial(of: enumeration, variable: .init("X"))
            }
        }
    }
#endif
