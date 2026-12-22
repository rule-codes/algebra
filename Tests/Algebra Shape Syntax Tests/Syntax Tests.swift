#if Syntax
    import SwiftParser
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Testing
    import Algebra_Shape_Syntax

    private func parsed<Node: DeclSyntaxProtocol>(_ source: String, as type: Node.Type) throws -> Node {
        try #require(Parser.parse(source: source).statements.first?.item.as(type))
    }

    private func expression(_ source: String, parameters: Set<String> = ["A"]) throws -> Algebra.Shape.Syntax.Expression {
        let structure = try parsed("struct S { let value: \(source) }", as: StructDeclSyntax.self)
        let type = try #require(Algebra.Shape.Syntax.Properties(structure).fields.first?.type)
        return .init(type, parameters: parameters)
    }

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

    extension `Syntax Tests`.`Swift syntax reads as a shape only where its form is known` {
        @Test
        func `an inherited type is found by name, qualified or not, on a struct, enum or protocol`() throws {
            typealias Conformance = Algebra.Shape.Syntax.Conformance
            let structure = try parsed("struct S: Swift.Sendable {}", as: StructDeclSyntax.self)
            #expect(Conformance.contains("Sendable", in: structure))
            #expect(!Conformance.contains("Hashable", in: structure))
            let enumeration = try parsed("enum E: Swift::Hashable {}", as: EnumDeclSyntax.self)
            #expect(Conformance.contains("Hashable", in: enumeration))
            let requirement = try parsed("protocol P: Sendable {}", as: ProtocolDeclSyntax.self)
            #expect(Conformance.contains("Sendable", in: requirement))
            #expect(!Conformance.contains("Sendable", in: try parsed("actor A {}", as: ActorDeclSyntax.self)))
            #expect(!Conformance.contains("Sendable", in: try parsed("struct T {}", as: StructDeclSyntax.self)))
        }

        @Test
        func `a type is spelled again with its parameters replaced`() throws {
            let cases: [(String, String)] = [
                ("A", "B"),
                ("Int", "Int"),
                ("[A]", "[B]"),
                ("A?", "(B)?"),
                ("(first: A, _: Int, A)", "(first: B, Int, B)"),
                ("(A, A) -> Int", "(B, B) -> Int"),
                ("Set<A>", "Set<A>"),
            ]
            for (source, spelled) in cases {
                #expect(try expression(source).spelling(replacing: ["A": "B"]) == spelled)
            }
            #expect(try expression("A").spelling(replacing: [:]) == "A")
        }

        @Test
        func `a tuple reports the first unsupported type it holds`() throws {
            #expect(
                try expression("(Int, Set<A>)").diagnostic
                    == "unsupported type constructor, effect, or ownership in `Set<A>`; supply an explicit implementation"
            )
            #expect(try expression("(Int, A)").diagnostic == nil)
        }

        @Test
        func `a stored property says whether it is mutable and how it starts`() throws {
            let structure = try parsed(
                "struct S { let fixed: Int = 1; var free: Int }",
                as: StructDeclSyntax.self
            )
            let fields = Algebra.Shape.Syntax.Properties(structure).fields
            #expect(fields.map(\.isMutable) == [false, true])
            #expect(fields.map { $0.initial?.trimmedDescription } == ["1", nil])
        }

        @Test
        func `a record writes its spelling, unpacking, declarations and initializer`() throws {
            let record = try Algebra.Shape.Syntax.Record([
                .init("first", type: "Int", label: "_", initial: "0", mutable: false),
                .init("second", type: "String", access: "private "),
            ])
            #expect(record.spelling == "(Int, String)")
            #expect(record.unpacking("value").expression == "(value.0, value.1)")
            #expect(record.declarations(access: "public ") == ["public let first: Int = 0", "private var second: String"])
            #expect(
                try record.initializer(access: "public ", prelude: "check()")
                    == "public init(_ first: Int = 0, second: String) {\ncheck()\nself.first = first\nself.second = second\n}"
            )
            #expect(
                try record.initializer(access: "", parameters: ["second"])
                    == "init(second: String) {\nself.second = second\n}"
            )
            let single = try record.selecting(["second"])
            #expect(single.spelling == "String")
            #expect(single.unpacking("value").expression == "value")
            #expect(try record.selecting([]).spelling == "Void")
        }

        @Test
        func `the payloads of a case give their labels and the arguments that name them`() throws {
            typealias Recursion = Algebra.Shape.Syntax.Recursion
            let enumeration = try parsed("enum E { case empty, full(count: Int, _ other: E, Int) }", as: EnumDeclSyntax.self)
            let elements = Recursion.elements(of: enumeration)
            #expect(Recursion.parameters(of: elements[0]).isEmpty)
            let parameters = Recursion.parameters(of: elements[1])
            #expect(parameters.map { Recursion.label(of: $0) } == ["count", nil, nil])
            #expect(Recursion.arguments(of: parameters) == "count: value0, value1, value2")
        }

        @Test
        func `a recursive enum is a sum of products with its own occurrences as the variable`() throws {
            let variable = Algebra.Shape.Variable("X")
            let list = try parsed("enum List<A> { case end; indirect case node(A, List<A>) }", as: EnumDeclSyntax.self)
            #expect(
                try Algebra.Shape.Syntax.Recursion.polynomial(of: list, variable: variable)
                    == .sum([
                        .product([]),
                        .product([.atom(.init("A", scope: ["Swift"])), .variable(variable)]),
                    ])
            )
        }

        @Test
        func `an enum without generic parameters recurses through its own name`() throws {
            typealias Recursion = Algebra.Shape.Syntax.Recursion
            let chain = try parsed("enum Chain { case end; indirect case link(Int, Chain) }", as: EnumDeclSyntax.self)
            let type = try #require(Recursion.parameters(of: Recursion.elements(of: chain)[1]).last?.type)
            #expect(Recursion.isRecursive(type, in: chain))
            #expect(throws: Never.self) { try Recursion.validate(chain) }
        }

        @Test
        func `a namespace rejects mutually recursive enums and takes one that refers one way`() throws {
            typealias Recursion = Algebra.Shape.Syntax.Recursion
            let mutual = try parsed(
                "enum N { enum A { case b(B) }; enum B { case a(A) } }",
                as: EnumDeclSyntax.self
            )
            #expect(throws: Algebra.Shape.Failure.self) { try Recursion.validate(namespace: mutual) }
            let oneWay = try parsed("enum N { enum A { case b(B) }; enum B { case end } }", as: EnumDeclSyntax.self)
            #expect(throws: Never.self) { try Recursion.validate(namespace: oneWay) }
        }

        @Test
        func `the mapping members of an enum rebuild each case with its payloads transformed`() throws {
            let enumeration = try parsed(
                "public enum Value<A> { case none, one(item: A), many([A], A?, (A, label: A)) }",
                as: EnumDeclSyntax.self
            )
            let members = try Algebra.Shape.Syntax.Mapping.members(
                of: enumeration,
                method: "map",
                parameters: [.init("B", forward: "transform")]
            )
            let source = try #require(members.first).description
            #expect(
                source == """
                    public func map<B>(_ transform: (A) -> B) -> Value<B> {
                        switch self { case .none: return .none
                    case let .one(value0): return .one(item: transform(value0))
                    case let .many(value0, value1, value2): return .many((value0).map { element0 in transform(element0) }, (value1).map { element0 in transform(element0) }, (transform((value2).0), label: transform((value2).1))) }
                    }
                    """
            )
        }

        @Test
        func `mapping members need a struct or an enum with the parameters they map`() throws {
            typealias Mapping = Algebra.Shape.Syntax.Mapping
            let other = try parsed("actor A {}", as: ActorDeclSyntax.self)
            #expect(throws: Algebra.Shape.Failure.self) {
                try Mapping.members(of: other, method: "map", parameters: [.init("B", forward: "f")])
            }
            let constrained = try parsed("enum E<A: Sendable> { case one(A) }", as: EnumDeclSyntax.self)
            #expect(throws: Algebra.Shape.Failure.self) {
                try Mapping.members(of: constrained, method: "map", parameters: [.init("B", forward: "f")])
            }
        }
    }
#endif

#if Syntax
    extension `Syntax Tests` {
        @Suite struct `A derived mapping keeps what the declaration says` {}
    }

    extension `Syntax Tests`.`A derived mapping keeps what the declaration says` {

        static func map(_ source: String) throws -> String {
            let declaration = try #require(Parser.parse(source: source).statements.first?.item.as(DeclSyntax.self))
            if let structure = declaration.as(StructDeclSyntax.self) { return try map(structure) }
            return try map(try #require(declaration.as(EnumDeclSyntax.self)))
        }

        static func map(_ declaration: some DeclGroupSyntax) throws -> String {
            try Algebra.Shape.Syntax.Mapping.members(
                of: declaration,
                method: "map",
                parameters: [.init("Mapped", forward: "transform")]
            ).map(\.description).joined()
        }

        static func refuses(_ source: String) -> Bool {
            do {
                _ = try map(source)
                return false
            } catch {
                return true
            }
        }

        @Test
        func `storage and cases inside an if are refused, not dropped`() {
            #expect(Self.refuses("struct S<A> { let v: A\n #if DEBUG\n var n: Int = 0\n #endif\n }"))
            #expect(Self.refuses("enum E<A> { case a(A)\n #if DEBUG\n case b\n #endif\n }"))
        }

        @Test
        func `what the derivation cannot carry is refused`() {
            #expect(Self.refuses("struct S<A> { @Wrapper var v: A }"))
            #expect(Self.refuses("struct S<A>: ~Copyable { let v: A }"))
            #expect(Self.refuses("struct S<A> { struct Inner {}; let inner: Inner; let v: A }"))
        }

        @Test
        func `a function that returns a tuple is called once`() throws {
            let text = try Self.map("struct S<A> { let run: () -> (A, A) }")
            #expect(text.split(separator: "(self.run)()").count == 2)
        }

        @Test
        func `cases that share a name are refused, not confused`() {
            #expect(Self.refuses("enum E<A> { case moved(from: A), moved(to: A) }"))
        }

        @Test
        func `a recursive payload is mapped, not copied`() throws {
            let text = try Self.map("indirect enum L<A> { case empty; case cons(A, Self) }")
            #expect(text.contains("value1.map(transform)"))
        }

        @Test
        func `the derived parameter does not hide a type of the same name`() throws {
            #expect(try Self.map("struct B<Mapped> { let v: Mapped }").contains("func map<Mapped_>"))
        }

        @Test
        func `an alias is written out`() throws {
            let text = try Self.map("struct S<A> { typealias Pair = (A, A); let p: Pair }")
            #expect(text.contains("transform((self.p).0)"))
        }

        @Test
        func `an implicitly unwrapped field is an optional one, and a keyword needs no backticks after a dot`() throws {
            #expect(try Self.map("struct S<A> { let n: A! }").contains("(self.n).map"))
            #expect(try Self.map("struct S<A> { let `default`: A }").contains("default: transform(self.default)"))
        }
    }
#endif
