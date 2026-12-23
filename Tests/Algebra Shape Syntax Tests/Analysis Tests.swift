#if Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing
    import Algebra_Shape_Syntax

    private func type(_ source: String) -> TypeSyntax? {
        let file = Parser.parse(source: "struct S<A> { let value: \(source) }")
        guard let declaration = file.statements.first?.item.as(StructDeclSyntax.self) else { return nil }
        return Algebra.Shape.Syntax.Properties(declaration).fields.first?.type
    }
    @Test func `polarity tracks nested arrows`() throws {
        #expect(
            Algebra.Shape.Syntax.Expression(try #require(type("[A?]")), parameters: ["A"]).polarity(of: "A") == .positive
        )
        #expect(
            Algebra.Shape.Syntax.Expression(try #require(type("(A) -> Int")), parameters: ["A"]).polarity(of: "A")
                == .negative
        )
        let mixed = Algebra.Shape.Syntax.Expression(try #require(type("(A) -> A")), parameters: ["A"])
        #expect(mixed.polarity(of: "A") == [.positive, .negative])
        #expect(throws: Algebra.Shape.Failure.self) {
            try Algebra.Shape.Syntax.Mapping.apply(mixed, to: "value", forward: [:], backward: ["A": "f"])
        }
        #expect(
            Algebra.Shape.Syntax.Expression(try #require(type("((A) -> Int) -> Int")), parameters: ["A"]).polarity(of: "A")
                == .positive
        )
    }
    @Test(arguments: ["Unknown<A>", "(A) async -> Int", "(inout A) -> Void", "@Sendable (A) -> Int"])
    func `unsupported shapes stay visible`(_ source: String) throws {
        let shape = Algebra.Shape.Syntax.Expression(try #require(type(source)), parameters: ["A"])
        #expect(shape.diagnostic != nil)
        #expect(shape.polarity(of: "A").contains(.unknown))
    }
    @Test func `constants and qualified names are not generic positions`() throws {
        let shape = Algebra.Shape.Syntax.Expression(try #require(type("String")), parameters: ["A"])
        #expect(shape.polarity(of: "A").isEmpty)
        #expect(shape.isPolynomial)
    }
    @Test(arguments: [
        "indirect enum Tree<A> { case node(Tree<Int>) }",
        "indirect enum Tree<A> { case node([Tree<A>]) }",
    ])
    func `nonregular recursion is rejected`(_ source: String) throws {
        let file = Parser.parse(source: source)
        let declaration = try #require(file.statements.first?.item.as(EnumDeclSyntax.self))
        #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Syntax.Recursion.validate(declaration) }
    }
    @Test func `regular generic recursion is accepted`() throws {
        let file = Parser.parse(
            source: "indirect enum Tree<A> { case leaf(A); case node(Tree<A>, Self) }"
        )
        try Algebra.Shape.Syntax.Recursion.validate(
            try #require(file.statements.first?.item.as(EnumDeclSyntax.self))
        )
    }
    @Test(arguments: ["let value = 1", "var value: Int { didSet {} }", "lazy var value: Int = 1"])
    func `invalid stored construction is diagnosed`(_ property: String) throws {
        let file = Parser.parse(source: "struct S { \(property) }")
        let declaration = try #require(file.statements.first?.item.as(StructDeclSyntax.self))
        #expect(!Algebra.Shape.Syntax.Properties(declaration, memberwise: .required).diagnostics.isEmpty)
    }

    @Test(arguments: ["@Column(as: Text.self) var value: Int", "@Wrapped var value: Int", "@available(*, deprecated) let value: Int"])
    func `an attributed stored property is a field`(_ property: String) throws {
        let file = Parser.parse(source: "struct S { \(property) }")
        let declaration = try #require(file.statements.first?.item.as(StructDeclSyntax.self))
        let properties = Algebra.Shape.Syntax.Properties(declaration, memberwise: .required)
        #expect(properties.diagnostics.isEmpty)
        #expect(properties.fields.map(\.name) == ["value"])
    }

    @Test func `visible mutual recursion is rejected`() throws {
        let source = Parser.parse(
            source: "enum Domain { indirect enum A { case b(B) }; indirect enum B { case a(A) } }"
        )
        let declaration = try #require(source.statements.first?.item.as(EnumDeclSyntax.self))
        #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Syntax.Recursion.validate(namespace: declaration) }
    }

    @Test func `syntax and handwritten descriptions agree`() throws {
        let parsed = Algebra.Shape.Syntax.Expression(try #require(type("([A?], (A) -> Int)")), parameters: ["A"])
        let hand = Algebra.Shape.Expression.product([
            .list(.optional(.variable(.init("A")))),
            .exponential(
                domain: .product([.variable(.init("A"))]),
                codomain: .atom(.init("Int", scope: ["Swift"]))
            ),
        ])
        #expect(parsed.algebra == hand)
        #expect(parsed.algebra.polarity(of: .init("A")) == [.positive, .negative])
    }

    @Test func `syntax preserves labels while core selects coordinates`() throws {
        let record = try Algebra.Shape.Syntax.Record([
            .init("name", type: "String", label: "_"),
            .init("count", type: "Int", initial: "0"),
        ])
        let selected = try record.selecting(["count", "name"])
        let declaration = try selected.initializer(access: "public ")
        #expect(declaration.contains("count: Int = 0, _ name: String"))
        #expect(declaration.contains("self.name = name"))
        #expect(throws: Algebra.Shape.Failure.self) { try record.selecting(["missing"]) }
    }

    @Test func `lists are traversable but not finite polynomials`() throws {
        let parsed = Algebra.Shape.Syntax.Expression(try #require(type("[A]")), parameters: ["A"])
        #expect(parsed.isTraversable)
        #expect(!parsed.isPolynomial)
    }

    @Test func `traversal interprets positions in declaration order`() throws {
        func positions(_ source: String) throws -> [String] {
            try Algebra.Shape.Syntax.Traversal.interpret(
                Algebra.Shape.Syntax.Expression(try #require(type(source)), parameters: ["A"]),
                value: "root",
                parameter: "A",
                constant: { _, _ in [] },
                transform: { [$0] },
                collection: { optional, _, binding, positions in
                    [optional ? "optional" : "list", binding] + positions
                },
                product: { _, fields, _ in fields.flatMap { $0.1 } }
            )
        }
        #expect(
            try positions("(Int, [A?], A)") == [
                "list", "element1", "optional", "element2", "element2", "(root).2",
            ]
        )
        #expect(throws: Algebra.Shape.Failure.self) { try positions("(A) -> Int") }
        #expect(throws: Algebra.Shape.Failure.self) { try positions("Unknown<A>") }
    }

    @Test func `traversal over several parameters says which one each position holds`() throws {
        let positions: [String] = try Algebra.Shape.Syntax.Traversal.interpret(
            Algebra.Shape.Syntax.Expression(try #require(type("(A, [Rest], Int)")), parameters: ["A", "Rest"]),
            value: "root",
            parameters: ["A", "Rest"],
            constant: { _, _ in [] },
            transform: { ["\($0) \($1)"] },
            collection: { _, _, _, positions in positions },
            product: { _, fields, _ in fields.flatMap { $0.1 } }
        )
        #expect(positions == ["A (root).0", "Rest element1"])
    }

    @Test func `a static property inside a conditional block is not conditional storage`() throws {
        let file = Parser.parse(source: "struct S { var a: Int\n#if DEBUG\nstatic var b: Int = 1\n#endif\n}")
        let declaration = try #require(file.statements.first?.item.as(StructDeclSyntax.self))
        #expect(Algebra.Shape.Syntax.Properties(declaration, memberwise: .required).diagnostics.isEmpty)
    }

    @Test func `an initializer inside a conditional block is a custom initializer`() throws {
        let file = Parser.parse(source: "struct S { var a: Int\n#if DEBUG\ninit(b: Int) { a = b }\n#endif\n}")
        let declaration = try #require(file.statements.first?.item.as(StructDeclSyntax.self))
        let analysis = Algebra.Shape.Syntax.Properties(declaration, memberwise: .required)
        #expect(analysis.hasCustomInitializer)
        #expect(!analysis.diagnostics.isEmpty)
    }
#endif
