#if Syntax
    import Algebra_Shape_Syntax
    import SwiftParser
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Testing

    @Suite struct `Algebra.Shape.Syntax.Mapping Tests` {
        typealias Mapping = Algebra.Shape.Syntax.Mapping

        static func declaration(_ source: String) throws -> any DeclGroupSyntax {
            try #require(Parser.parse(source: source).statements.first?.item.asProtocol((any DeclGroupSyntax).self))
        }

        static func expression(_ source: String) throws -> Algebra.Shape.Syntax.Expression {
            let structure = try #require(try declaration("struct S { let value: \(source) }").as(StructDeclSyntax.self))
            let type = try #require(Algebra.Shape.Syntax.Properties(structure).fields.first?.type)
            return .init(type, parameters: ["A", "B"])
        }

        @Test
        func `type parameters asked under one name avoid the declaration and each other`() throws {
            let written = try Mapping.members(
                of: Self.declaration("struct S<X, Y, Z> { let x: X; let y: Y; let z: Z; var T_: Int }"),
                method: "map",
                parameters: [.init("T", forward: "f"), .init("T", forward: "g"), .init("T_", forward: "h")]
            ).map(\.description).joined()
            #expect(written.contains("func map<T, T__, T___>"))
        }

        @Test(arguments: ["struct S<A, A> { let value: A }", "enum E<A, A> { case value(A) }"])
        func `two generic parameters of one name are an error, not a crash of the macro`(_ source: String) throws {
            let failure = #expect(throws: Algebra.Shape.Failure.self) {
                try Mapping.members(
                    of: Self.declaration(source),
                    method: "map",
                    parameters: [.init("B", forward: "f"), .init("C", forward: "g")]
                )
            }
            #expect(failure?.description == "does not support two generic parameters of one name")
        }

        @Test(arguments: [
            ("Int", "x"),
            ("A", "f(x)"),
            ("[A]", "(x).map { element0 in f(element0) }"),
            ("[A?]", "(x).map { element0 in (element0).map { element1 in f(element1) } }"),
            ("(A, _: Int, b: [A])", "(f((x).0), (x).1, b: ((x).2).map { element1 in f(element1) })"),
            ("() -> A", "{ f((x)()) }"),
            ("(B) -> A", "{ argument0_0 in f((x)(g(argument0_0))) }"),
            ("(Int, B) -> (A, A)", "{ argument0_0, argument0_1 in let output0 = (x)(argument0_0, g(argument0_1))\nreturn (f((output0).0), f((output0).1)) }"),
            ("((A) -> Int) -> Int", "{ argument0_0 in (x)({ argument1_0 in (argument0_0)(f(argument1_0)) }) }"),
            ("(Int) -> () -> Int", "x"),
        ])
        func `a mapping is written out along the type it maps`(_ source: String, _ written: String) throws {
            let mapped = try Mapping.apply(Self.expression(source), to: "x", forward: ["A": "f"], backward: ["B": "g"])
            #expect(mapped == written)
        }

        @Test(arguments: ["B", "[B]", "(A) -> Int", "Set<A>", "(Int, Set<A>)"])
        func `a parameter where no function reaches it is an error`(_ source: String) throws {
            let expression = try Self.expression(source)
            #expect(throws: Algebra.Shape.Failure.self) {
                try Mapping.apply(expression, to: "x", forward: ["A": "f"], backward: ["B": "g"])
            }
        }

        @Test
        func `an attribute the memberwise initializer ignores leaves a property mapped, and one inside if does not`() throws {
            func map(_ source: String) throws -> String {
                try Mapping.members(of: Self.declaration(source), method: "map", parameters: [.init("B", forward: "f")])
                    .map(\.description).joined()
            }
            #expect(try map("struct S<A> { @available(*, deprecated) let a: A }").contains(".init(a: f(self.a))"))
            #expect(throws: Algebra.Shape.Failure.self) { try map("struct S<A> {\n#if DEBUG\n@Wrapper\n#endif\nlet a: A }") }
        }

        @Test
        func `a stored type without a known form is refused with its diagnostic`() throws {
            let failure = #expect(throws: Algebra.Shape.Failure.self) {
                try Mapping.members(
                    of: Self.declaration("struct S<A> { let a: Set<A> }"),
                    method: "map",
                    parameters: [.init("B", forward: "f")]
                )
            }
            #expect(failure?.description.hasPrefix("unsupported type constructor") == true)
        }

        @Test(arguments: ["[Set<A>]", "Set<A>?", "(Set<A>) -> Int", "() -> Set<A>"])
        func `an unsupported type is reported from inside an array, an optional and a function`(_ source: String) throws {
            #expect(try Self.expression(source).diagnostic?.contains("`Set<A>`") == true)
        }

        @Test
        func `a record is constructed without the label that its initializer leaves out`() throws {
            let record = try Algebra.Shape.Syntax.Record([
                .init("first", type: "Int", label: "_"), .init("second", type: "Int"),
            ])
            #expect(try record.constructing("Pair", from: record.projecting("x")) == "Pair(x.first, second: x.second)")
        }
    }
#endif
