#if Syntax
    import SwiftParser
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Testing
    import Algebra_Shape_Macro_Support

    enum `Syntax Tests` {}

    extension `Syntax Tests` {
        @Suite struct `Swift syntax reads as a shape only where its form is known` {}
    }

    extension `Syntax Tests`.`Swift syntax reads as a shape only where its form is known` {

        static func type(_ source: String) -> TypeSyntax? {
            let file = Parser.parse(source: "struct S<A> { let value: \(source) }")
            guard let declaration = file.statements.first?.item.as(StructDeclSyntax.self) else { return nil }
            return Algebra.Shape.Syntax.Properties(declaration).fields.first?.type
        }

        static func shape(_ source: String) -> Algebra.Shape.Syntax.Expression? {
            type(source).map { Algebra.Shape.Syntax.Expression($0, parameters: ["A"]) }
        }

        static func enumeration(_ source: String) -> EnumDeclSyntax? {
            Parser.parse(source: source).statements.first?.item.as(EnumDeclSyntax.self)
        }

        static func structure(_ source: String) -> StructDeclSyntax? {
            Parser.parse(source: source).statements.first?.item.as(StructDeclSyntax.self)
        }

        static let a = Algebra.Shape.Variable("A")

        @Test
        func `A type that names no parameter is a constant atom, and a module-qualified name is never a parameter`() throws {
            #expect(try #require(Self.shape("Set<Int>")).algebra == .atom(.init("Set<Int>", scope: ["Swift"])))
            #expect(try #require(Self.shape("Example.A")).algebra == .atom(.init("Example.A", scope: ["Swift"])))
        }

        @Test
        func `Arrays, optionals and their Swift spellings are recognised`() throws {
            for source in ["[A]", "Array<A>", "Swift.Array<A>"] {
                #expect(try #require(Self.shape(source)).algebra == .list(.variable(Self.a)))
            }
            for source in ["A?", "Optional<A>", "Swift.Optional<A>"] {
                #expect(try #require(Self.shape(source)).algebra == .optional(.variable(Self.a)))
            }
        }

        @Test
        func `A single unlabelled tuple element unwraps and a function's parameters always form a product`() throws {
            #expect(try #require(Self.shape("(A)")).algebra == .variable(Self.a))
            #expect(try #require(Self.shape("(value: A)")).algebra == .product([.variable(Self.a)]))
            #expect(
                try #require(Self.shape("(A) -> Int")).algebra
                    == .exponential(domain: .product([.variable(Self.a)]), codomain: .atom(.init("Int", scope: ["Swift"])))
            )
        }

        @Test(arguments: ["(A...) -> Int", "Set<A>", "(A) throws -> Int"])
        func `A variadic, an effect or any other generic is unsupported, with a diagnostic and an unknown polarity`(
            _ source: String
        ) throws {
            let shape = try #require(Self.shape(source))
            #expect(shape.diagnostic != nil)
            #expect(shape.polarity(of: "A") == .unknown)
        }

        @Test
        func `A recursive payload is Self or the enum applied to its own parameters, whitespace aside`() throws {
            try Algebra.Shape.Syntax.Recursion.validate(
                try #require(Self.enumeration("indirect enum Tree<A, B> { case node(Tree< A,  B >, Self) }"))
            )
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Syntax.Recursion.validate(
                    try #require(Self.enumeration("indirect enum Tree<A, B> { case node(Tree<B, A>) }"))
                )
            }
        }

        @Test
        func `A recursive enum needs unconstrained parameters`() throws {
            for source in [
                "indirect enum Tree<A: Equatable> { case node(Self) }",
                "indirect enum Tree<A> where A: Equatable { case node(Self) }",
            ] {
                let declaration = try #require(Self.enumeration(source))
                #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Syntax.Recursion.validate(declaration) }
            }
        }

        @Test
        func `The interpreter fixes the spelling of structural forms`() throws {
            let int = Algebra.Shape.Atom("Int")
            let interpreter = Algebra.Shape.Syntax.Interpretation(atoms: [int: TypeSyntax(stringLiteral: "Int")])
            #expect(try interpreter.type(.zero).trimmedDescription == "Swift.Never")
            #expect(try interpreter.type(.unit).trimmedDescription == "Swift.Void")
            #expect(try interpreter.type(.product([.atom(int), .unit])).trimmedDescription == "(Int, Swift.Void)")
            #expect(try interpreter.type(.list(.atom(int))).trimmedDescription == "[Int]")
            #expect(
                try interpreter.type(.exponential(domain: .atom(int), codomain: .unit)).trimmedDescription
                    == "(Int) -> Swift.Void"
            )
        }

        @Test
        func `A supplied representation is taken only for sums, effects and opaque constructors`() throws {
            let effect = Algebra.Shape.Atom("Async")
            let supplied = TypeSyntax(stringLiteral: "Supplied")
            let accepted: [Algebra.Shape.Expression] = [
                .sum([.unit, .unit]), .effect(effect, .unit), .opaque(effect, []),
            ]
            for expression in accepted {
                let interpreter = Algebra.Shape.Syntax.Interpretation(representations: [expression: supplied])
                #expect(try interpreter.type(expression).trimmedDescription == "Supplied")
            }
            for expression in [Algebra.Shape.Expression.unit, .product([]), .list(.unit)] {
                let interpreter = Algebra.Shape.Syntax.Interpretation(representations: [expression: supplied])
                #expect(throws: Algebra.Shape.Failure.self) { try interpreter.type(expression) }
            }
        }

        @Test
        func `Generated coproduct cases are numbered from branch0`() throws {
            let declaration = try Algebra.Shape.Syntax.Interpretation().coproduct(
                [.unit, .zero],
                named: .identifier("Choice")
            )
            #expect(declaration.description.contains("case branch0(Swift.Void)"))
            #expect(declaration.description.contains("case branch1(Swift.Never)"))
        }

        @Test
        func `A generated record marks function fields and the named fields as escaping, and rejects other names`() throws {
            let int = Algebra.Shape.Atom("Int")
            let interpreter = Algebra.Shape.Syntax.Interpretation(atoms: [int: TypeSyntax(stringLiteral: "Int")])
            let record = try Algebra.Shape.Record([
                .init("action", .exponential(domain: .atom(int), codomain: .unit)),
                .init("value", .atom(int)),
                .init("count", .atom(int)),
            ])
            let declaration = try interpreter.record(record, named: .identifier("Box"), escaping: ["value"])
                .description
            #expect(declaration.contains("action: @escaping (Int) -> Swift.Void"))
            #expect(declaration.contains("value: @escaping Int"))
            #expect(declaration.contains("count: Int"))
            #expect(!declaration.contains("count: @escaping"))
            #expect(throws: Algebra.Shape.Failure.self) {
                try interpreter.record(record, named: .identifier("Box"), escaping: ["missing"])
            }
        }

        @Test
        func `A product interpretation runs only cartesian maps`() throws {
            let value = Algebra.Shape.Expression.atom(.init("Number"))
            let whole = Algebra.Shape.Syntax.Interpretation.Product.product([.value("left"), .value("right")])
            let projection = try Algebra.Shape.Morphism.projection([value, value], at: 0)
            #expect(try whole.applying(.identity(.product([value, value]))).expression == "(left, right)")
            #expect(try whole.applying(projection).expression == "left")
            #expect(try whole.applying(.terminal(from: .product([value, value]))).expression == "()")
            let injection = try Algebra.Shape.Morphism.injection([value, value], at: 0)
            #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Syntax.Interpretation.Product.value("x").applying(injection) }
            let distribution = Algebra.Shape.Morphism.distribution(value, over: [value])
            #expect(throws: Algebra.Shape.Failure.self) { try whole.applying(distribution) }
        }

        @Test(arguments: [
            "struct Box<A, B> { let value: A }",
            "struct Box<A: Equatable> { let value: A }",
            "struct Box<A> where A: Equatable { let value: A }",
            "enum Box<A: Equatable> { case value(A) }",
            "class Box<A> { let value: A }",
        ])
        func `Mapping members need a struct or enum with one unconstrained parameter per mapping`(_ source: String) throws {
            let declaration = try #require(
                Parser.parse(source: source).statements.first?.item.asProtocol((any DeclGroupSyntax).self)
            )
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Syntax.Mapping.members(
                    of: declaration,
                    method: "map",
                    parameters: [.init("T", forward: "transform")]
                )
            }
        }

        @Test
        func `Every mapping argument escapes once any mapping goes backward or any field holds a function`() throws {
            func members(_ source: String, _ parameters: [Algebra.Shape.Syntax.Mapping.Parameter]) throws -> String {
                let declaration = try #require(Self.structure(source))
                return try Algebra.Shape.Syntax.Mapping.members(of: declaration, method: "map", parameters: parameters)
                    .map(\.description).joined()
            }
            let plain = try members("struct Box<A> { let value: A }", [.init("T", forward: "transform")])
            #expect(plain.contains("_ transform: (A) -> T"))
            let both = try members(
                "struct Box<A> { let value: A }",
                [.init("T", forward: "transform", backward: "restore")]
            )
            #expect(both.contains("_ transform: @escaping (A) -> T"))
            #expect(both.contains("_ restore: @escaping (T) -> A"))
            let function = try members("struct Box<A> { let make: (Int) -> A }", [.init("T", forward: "transform")])
            #expect(function.contains("_ transform: @escaping (A) -> T"))
        }
    }
#endif
