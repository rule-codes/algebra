#if Syntax
    import Algebra_Shape_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    @Suite struct `Algebra.Shape.Syntax.Properties Tests` {
        static func properties(_ members: String) throws -> Algebra.Shape.Syntax.Properties {
            let file = Parser.parse(source: "struct S {\n\(members)\n}")
            let declaration = try #require(file.statements.first?.item.as(StructDeclSyntax.self))
            return Algebra.Shape.Syntax.Properties(declaration, memberwise: .required)
        }

        @Test(arguments: ["var a", "var a = 1, b: Int", "var a, b = 1"])
        func `a property that no annotation follows is reported`(_ members: String) throws {
            #expect(try !Self.properties(members).diagnostics.isEmpty)
        }

        @Test
        func `an if without members holds no storage and no initializer`() throws {
            let properties = try Self.properties("#if DEBUG\n#endif\nvar a: Int")
            #expect(properties.diagnostics.isEmpty)
            #expect(!properties.hasCustomInitializer)
        }

        @Test
        func `storage and an initializer in an if inside an if are found`() throws {
            let storage = try Self.properties("#if DEBUG\n#if os(Linux)\nvar a: Int\n#endif\n#endif")
            #expect(storage.diagnostics == ["does not support stored properties inside `#if`"])
            #expect(try Self.properties("#if DEBUG\n#if os(Linux)\ninit() {}\n#endif\n#endif").hasCustomInitializer)
        }
    }
#endif
