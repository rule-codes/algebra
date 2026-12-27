#if Syntax
    import Algebra_Shape_Syntax
    import SwiftParser
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Testing

    @Suite struct `Algebra.Shape.Syntax.Member Tests` {
        typealias Member = Algebra.Shape.Syntax.Member

        static func structure(_ source: String) throws -> StructDeclSyntax {
            try #require(Parser.parse(source: source).statements.first?.item.as(StructDeclSyntax.self))
        }

        @Test
        func `backticks go from a name of letters, digits and underscores only`() {
            #expect(Member.unescaped("`a1`") == "a1")
            #expect(Member.unescaped("`a_b`") == "a_b")
            #expect(Member.unescaped("`a b`") == "`a b`")
            #expect(Member.unescaped("``") == "``")
            #expect(Member.unescaped("`") == "`")
        }

        @Test(arguments: ["struct I {}", "enum I {}", "class I {}", "actor I {}", "typealias I<T> = [T]"])
        func `a stored type declared inside the struct is refused by name`(_ nested: String) throws {
            let structure = try Self.structure("struct S { \(nested); let v: I }")
            let failure = #expect(throws: Algebra.Shape.Failure.self) { try Member.resolving("I", in: structure) }
            #expect(failure?.description.contains("`I`") == true)
        }

        @Test
        func `an alias inside if is refused where it takes parameters and kept where it names none`() throws {
            let plain = try Self.structure("struct S {\n#if DEBUG\ntypealias X = Int\n#else\n#endif\nlet v: X }")
            #expect(try Member.resolving("X", in: plain).trimmedDescription == "X")
            let generic = try Self.structure("struct S {\n#if DEBUG\ntypealias X<T> = [T]\n#endif\nlet v: X<Int> }")
            #expect(throws: Algebra.Shape.Failure.self) { try Member.resolving("X<Int>", in: generic) }
        }

        @Test
        func `an alias of an alias is written out, and a member of another type keeps its name`() throws {
            let structure = try Self.structure("struct S { typealias E = F; typealias F = Int; let v: E }")
            #expect(try Member.resolving("E", in: structure).trimmedDescription == "Int")
            #expect(try Member.resolving("[Self.E?]", in: structure).trimmedDescription == "[Int?]")
            #expect(try Member.resolving("Other.E", in: structure).trimmedDescription == "Other.E")
        }

        @Test
        func `a nested type is refused through its own type and not through another`() throws {
            let structure = try Self.structure("struct S { struct I {}; let v: I }")
            #expect(throws: Algebra.Shape.Failure.self) { try Member.resolving("Self.I", in: structure) }
            #expect(throws: Algebra.Shape.Failure.self) { try Member.resolving("S.I", in: structure) }
            #expect(try Member.resolving("Other.I", in: structure).trimmedDescription == "Other.I")
        }
    }
#endif
