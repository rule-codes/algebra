#if Syntax
    import Algebra_Shape_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    @Suite
    struct `Algebra.Shape.Syntax.Availability Tests` {
        static func availability(_ source: String) throws -> String? {
            let declaration = try #require(
                Parser.parse(source: source).statements.first?.item.as(StructDeclSyntax.self)
            )
            return Algebra.Shape.Syntax.Availability.attributes(of: declaration.attributes)?.description
        }

        @Test(arguments: [
            "struct S {}",
            "@frozen struct S {}",
            "#if A\n@frozen\n#endif\nstruct S {}",
        ])
        func `a declaration without availability has none`(_ source: String) throws {
            #expect(try Self.availability(source) == nil)
        }

        @Test
        func `other attributes are left out`() throws {
            #expect(try Self.availability("@frozen\n@available(iOS 17, *)\nstruct S {}") == "\n@available(iOS 17, *)")
        }

        @Test
        func `the first clause with availability opens the condition`() throws {
            let source = """
                #if A
                @frozen
                #elseif B
                @available(iOS 17, *)
                #else
                @available(iOS 18, *)
                #endif
                struct S {}
                """
            let kept = try #require(try Self.availability(source))

            #expect(kept.contains("#if B"))
            #expect(!kept.contains("#elseif"))
            #expect(!kept.contains("@frozen"))
            #expect(kept.contains("#else"))
            #expect(kept.hasSuffix("#endif\n"))
        }

        @Test
        func `a nested condition is kept`() throws {
            let source = "#if A\n#if B\n@available(iOS 17, *)\n#endif\n#endif\nstruct S {}"
            let kept = try #require(try Self.availability(source))

            #expect(kept.contains("#if A"))
            #expect(kept.contains("#if B"))
            #expect(kept.contains("@available(iOS 17, *)"))
        }
    }
#endif
