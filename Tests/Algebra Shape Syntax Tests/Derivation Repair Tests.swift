#if Syntax
    import Foundation
    import SwiftParser
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Testing
    import Algebra_Shape_Syntax

    @Suite struct `Derivation Repair Tests` {
        typealias Syntax = Algebra.Shape.Syntax

        static let number = Algebra.Shape.Expression.atom(.init("Number", scope: ["Study"]))
        static let function = Algebra.Shape.Expression.exponential(domain: number, codomain: number)

        static func declaration<Node: DeclSyntaxProtocol>(_ source: String, as type: Node.Type) throws -> Node {
            try #require(Parser.parse(source: source).statements.first?.item.as(type))
        }

        static func structure(_ source: String) throws -> StructDeclSyntax {
            try declaration(source, as: StructDeclSyntax.self)
        }

        static func enumeration(_ source: String) throws -> EnumDeclSyntax {
            try declaration(source, as: EnumDeclSyntax.self)
        }

        static func type(_ source: String) throws -> TypeSyntax {
            let structure = try structure("struct S { let value: \(source) }")
            return try #require(Algebra.Shape.Syntax.Properties(structure).fields.first?.type)
        }

        static func members(
            of declaration: some DeclGroupSyntax,
            _ parameters: [Algebra.Shape.Syntax.Mapping.Parameter] = [.init("Mapped", forward: "transform")]
        ) throws -> String {
            try Algebra.Shape.Syntax.Mapping.members(of: declaration, method: "map", parameters: parameters)
                .map(\.description).joined()
        }

        static func interpreted(_ maps: [Algebra.Shape.Morphism]) throws -> [String] {
            let interpreter = Algebra.Shape.Syntax.Interpretation(
                atoms: [.init("Number", scope: ["Study"]): TypeSyntax(stringLiteral: "Int")]
            )
            var counter = 0
            return try maps.map { map in
                try interpreter.expression(map, appliedTo: ExprSyntax(stringLiteral: "input")) { hint in
                    counter += 1
                    return .identifier("_\(hint)\(counter)")
                }.description
            }
        }

        #if os(macOS) || os(Linux)
            static func swift(_ source: String) throws {
                let process = Process()
                let input = Pipe()
                let output = Pipe()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
                process.arguments = ["swift", "-swift-version", "6", "-"]
                process.standardInput = input
                process.standardOutput = output
                process.standardError = output
                try process.run()
                input.fileHandleForWriting.write(Data(source.utf8))
                try input.fileHandleForWriting.close()
                let diagnostic = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                process.waitUntilExit()
                #expect(process.terminationStatus == 0, "\(diagnostic)\n\(source)")
            }

            @Test
            func `maps over function values give code that compiles`() throws {
                let identity = Algebra.Shape.Morphism.identity(Self.function)
                let code = try Self.interpreted([
                    identity,
                    .pairing(from: Self.function, [identity, identity]),
                    identity.followed(by: identity),
                ])
                for expression in code {
                    try Self.swift("let input: (Int) -> Int = { $0 }\nlet result = \(expression)\n")
                }
            }

            @Test
            func `currying a product that holds a function gives code that compiles`() throws {
                let number = Self.number
                let function = Self.function
                let inner = try Algebra.Shape.Morphism.projection([number, function], at: 0).curried()
                let outer = try Algebra.Shape.Morphism.projection([function, number], at: 0).curried()
                let code = try Self.interpreted([inner, outer])
                try Self.swift("let input = 1\nlet result = \(code[0])\n")
                try Self.swift("let input: (Int) -> Int = { $0 }\nlet result = \(code[1])\n")
            }

            @Test
            func `a caller's function named like a bound name is not shadowed`() throws {
                let enumeration = try Self.enumeration("enum E<A> { case one(A) }")
                let first = try Self.members(of: enumeration, [.init("B", forward: "value0")])
                let structure = try Self.structure("struct S<A> { let many: [A] }")
                let second = try Self.members(of: structure, [.init("B", forward: "element0")])
                try Self.swift(
                    """
                    enum E<A> { case one(A) }
                    extension E {
                    \(first)
                    }
                    struct S<A> { let many: [A] }
                    extension S {
                    \(second)
                    }
                    guard case .one("1") = E.one(1).map({ "\\($0)" }) else { fatalError() }
                    precondition(S(many: [1]).map({ "\\($0)" }).many == ["1"])
                    """
                )
            }

            @Test
            func `a mapped function that returns a function is called once, when the outer one runs`() throws {
                let structure = try Self.structure("struct S<A> { var f: (Int) -> () -> A }")
                let members = try Self.members(of: structure)
                try Self.swift(
                    """
                    struct S<A> { var f: (Int) -> () -> A }
                    extension S {
                    \(members)
                    }
                    nonisolated(unsafe) var calls = 0
                    let mapped = S<Int>(f: { number in calls += 1; return { number } }).map({ "\\($0)" })
                    let inner = mapped.f(1)
                    precondition(calls == 1)
                    precondition(inner() == "1" && inner() == "1" && calls == 1)
                    """
                )
            }

            @Test
            func `a generated record takes a parenthesized function atom as escaping`() throws {
                let atom = Algebra.Shape.Atom("Action")
                let interpreter = Algebra.Shape.Syntax.Interpretation(
                    atoms: [atom: TypeSyntax(stringLiteral: "((Int) -> Int)")]
                )
                let record = try Algebra.Shape.Record([.init("action", .atom(atom))])
                try Self.swift("\(try interpreter.record(record, named: .identifier("Box")))\n")
            }
        #endif

        @Test
        func `an indirect case that names its generic enum bare is recursive`() throws {
            let list = try Self.enumeration("indirect enum List<A> { case cons(A, List), end }")
            try Algebra.Shape.Syntax.Recursion.validate(list)
            #expect(try Self.members(of: list).contains("value1.map(transform)"))
        }

        @Test
        func `parameters inside a type without a known form are replaced in its spelling`() throws {
            for (source, spelled) in [("Set<A>", "Set<B>"), ("[String: A]", "[String: B]"), ("(A.Element) -> A", "(B.Element) -> B")] {
                let expression = Algebra.Shape.Syntax.Expression(try Self.type(source), parameters: ["A"])
                #expect(expression.spelling(replacing: ["A": "B"]) == spelled)
            }
        }

        @Test
        func `a conformance is found on any type or extension, in a composition and behind an attribute`() throws {
            let sources = [
                "class C: Sendable {}", "actor C: Sendable {}", "extension C: Sendable {}",
                "struct C: Equatable & Sendable {}", "final class C: @unchecked Sendable {}",
            ]
            for source in sources {
                let file = Parser.parse(source: source)
                let declaration = try #require(
                    file.statements.first?.item.asProtocol((any DeclGroupSyntax).self)
                )
                let found = Algebra.Shape.Syntax.Conformance.contains("Sendable", in: declaration)
                #expect(found, "\(source)")
            }
        }

        @Test(arguments: ["[Tree]", "[Self]", "[Int: Tree]"])
        func `a generic struct that stores itself is refused, since its copy would keep the old type`(
            _ stored: String
        ) throws {
            let structure = try Self.structure("struct Tree<A> { let value: A; let children: \(stored) }")
            #expect(throws: Algebra.Shape.Failure.self) { try Self.members(of: structure) }
        }

        @Test
        func `an alias keeps its grouping where it is written out`() throws {
            for (alias, used, written) in [
                ("() -> Int", "F?", "(() -> Int)?"),
                ("any P", "F?", "(any P)?"),
                ("P & Q", "F.Type", "(P & Q).Type"),
            ] {
                let structure = try Self.structure("struct S { typealias F = \(alias); let v: \(used) }")
                let resolved = try Algebra.Shape.Syntax.Member.resolving(try Self.type(used), in: structure)
                #expect(resolved.trimmedDescription == written)
            }
        }

        @Test
        func `one annotation types every name before it`() throws {
            let structure = try Self.structure("struct S { var x, y: Int }")
            let properties = Algebra.Shape.Syntax.Properties(structure, memberwise: .required)
            #expect(properties.diagnostics.isEmpty)
            #expect(properties.fields.map(\.name) == ["x", "y"])
            #expect(properties.fields.map { $0.type.trimmedDescription } == ["Int", "Int"])
        }

        @Test
        func `an initialized constant is declared and never passed in or assigned again`() throws {
            let record = try Algebra.Shape.Syntax.Record([
                .init("first", type: "Int", initial: "0", mutable: false),
                .init("second", type: "String"),
            ])
            #expect(record.parameters == "second: String")
            #expect(try record.initializer(access: "") == "init(second: String) {\nself.second = second\n}")
            #expect(try record.initializer(access: "", parameters: ["first"]) == "init() {\n\n}")
            #expect(try record.constructing("Pair", from: record.projecting("source")) == "Pair(second: source.second)")
        }

        @Test(arguments: ["Swift.Error", "Swift::Error"])
        func `a standard library name equal to the enum's own is not a recursive occurrence`(_ name: String) throws {
            let enumeration = try Self.enumeration("enum Error<A> { case value(A), wrapped(any \(name)) }")
            #expect(throws: Never.self) { try Algebra.Shape.Syntax.Recursion.validate(enumeration) }
        }

        @Test
        func `an array named under another module is not a list`() throws {
            let expression = Algebra.Shape.Syntax.Expression(try Self.type("Foo::Array<A>"), parameters: ["A"])
            #expect(expression.diagnostic != nil)
        }

        @Test(arguments: ["Self.E", "X.E"])
        func `an alias named through its own type is written out`(_ stored: String) throws {
            let structure = try Self.structure("struct X<A> { typealias E = A; let v: \(stored) }")
            let resolved = try Algebra.Shape.Syntax.Member.resolving(try Self.type(stored), in: structure)
            #expect(resolved.trimmedDescription == "A")
        }

        @Test(arguments: [
            "struct S<A> { actor I {}; let v: A; let inner: I? }",
            "struct S<A> { struct I {}; let v: A; let inner: Self.I? }",
            "struct S<A> { struct I {}; let v: A; let inner: S.I? }",
        ])
        func `a nested type is refused however it is named`(_ source: String) throws {
            let structure = try Self.structure(source)
            #expect(throws: Algebra.Shape.Failure.self) { try Self.members(of: structure) }
        }

        #if os(macOS) || os(Linux)
            @Test
            func `an unavailable case is left out of the mapping`() throws {
                let source = "enum E<A> { case value(A), gone\n@available(*, unavailable)\ncase old, older(A) }"
                let members = try Self.members(of: try Self.enumeration(source))
                #expect(!members.contains("case .old"))
                try Self.swift("\(source)\nextension E {\n\(members)\n}\n")
            }

            @Test
            func `a case introduced later is mapped behind its availability`() throws {
                let source = "enum E<A> { case value(A)\n@available(macOS 99, *)\ncase future }"
                let members = try Self.members(of: try Self.enumeration(source))
                #expect(
                    members.contains(
                        "case .future: if #available(macOS 99, *) {\n    return .future\n} else {\n    fatalError(\"the case future is not available on this system\")\n}"
                    ),
                    "\(members)"
                )
                try Self.swift("\(source)\nextension E {\n\(members)\n}\n")
            }

            @Test(arguments: [
                "struct S<A> { let Score: A }",
                "struct transform<A> { let value: A }",
            ])
            func `a struct named like a stored property or a mapping function is still built`(_ source: String) throws {
                let structure = try Self.structure(source.replacingOccurrences(of: "S<A>", with: "Score<A>"))
                let members = try Self.members(of: structure)
                try Self.swift("\(structure.description)\nextension \(structure.name.text) {\n\(members)\n}\n")
            }
        #endif

        @Test(arguments: [
            "struct S<A> {\n#if os(Linux)\ntypealias X = A\n#else\ntypealias X = Int\n#endif\nlet v: X }",
            "struct S<A> { typealias Y = X\n#if DEBUG\ntypealias X = [A]\n#endif\nlet v: Y }",
            "struct S<A> {\n#if DEBUG\n#if os(Linux)\nstruct I {}\n#endif\n#endif\nlet v: A; let inner: I? }",
        ])
        func `a type declared inside if that could follow a parameter is refused`(_ source: String) throws {
            let structure = try Self.structure(source)
            #expect(throws: Algebra.Shape.Failure.self) { try Self.members(of: structure) }
        }

        @Test
        func `an alias inside if that names no parameter stays a constant`() throws {
            let structure = try Self.structure("struct S<A> {\n#if DEBUG\ntypealias X = Int\n#endif\nlet v: A; let n: X }")
            #expect(try Self.members(of: structure).contains("n: self.n"))
        }

        @Test(arguments: ["~Copyable", "~Escapable"])
        func `an enum that suppresses a conformance is refused`(_ suppressed: String) throws {
            let enumeration = try Self.enumeration("enum E<A>: \(suppressed) { case value(A) }")
            #expect(throws: Algebra.Shape.Failure.self) { try Self.members(of: enumeration) }
        }

        @Test
        func `a parameter pack is refused`() throws {
            let structure = try Self.structure("struct S<each A> { let v: Int }")
            #expect(throws: Algebra.Shape.Failure.self) { try Self.members(of: structure) }
            let enumeration = try Self.enumeration("enum E<each A> { case value }")
            #expect(throws: Algebra.Shape.Failure.self) { try Self.members(of: enumeration) }
        }

        @Test
        func `an alias of Self is a recursive payload`() throws {
            let enumeration = try Self.enumeration("indirect enum L<A> { typealias N = Self; case end, cons(A, N) }")
            #expect(try Self.members(of: enumeration).contains("value1.map(transform)"))
            let variable = Algebra.Shape.Variable("X")
            #expect(
                try Algebra.Shape.Syntax.Recursion.polynomial(of: enumeration, variable: variable)
                    == .sum([.product([]), .product([.atom(.init("A", scope: ["Swift"])), .variable(variable)])])
            )
        }

        @Test
        func `backticks stay on a name that starts with a digit and on inout`() {
            #expect(Algebra.Shape.Syntax.Member.unescaped("`1st`") == "`1st`")
            #expect(Algebra.Shape.Syntax.Member.unescaped("`inout`") == "`inout`")
            #expect(Algebra.Shape.Syntax.Member.unescaped("`var`") == "var")
        }

        @Test
        func `derived type parameters stay distinct from each other`() throws {
            let structure = try Self.structure("struct S<X, Y> { let x: X; let y: Y; var B: Int }")
            let text = try Self.members(of: structure, [.init("B", forward: "f"), .init("B_", forward: "g")])
            #expect(text.contains("func map<B_, B__>"))
        }

        @Test
        func `a computed property that names didSet is not observed`() throws {
            let structure = try Self.structure("struct S { var on: Bool { flags.didSet } }")
            #expect(Algebra.Shape.Syntax.Properties(structure).diagnostics.isEmpty)
        }

        @Test
        func `an observed stored property inside if is not dropped`() throws {
            let structure = try Self.structure("struct S {\n#if DEBUG\nvar v: Int = 0 { didSet {} }\n#endif\n}")
            #expect(!Algebra.Shape.Syntax.Properties(structure).diagnostics.isEmpty)
        }

        @Test
        func `an initializer inside if is a custom initializer`() throws {
            let structure = try Self.structure("struct S {\nlet v: Int\n#if DEBUG\ninit() { v = 0 }\n#endif\n}")
            #expect(Algebra.Shape.Syntax.Properties(structure).hasCustomInitializer)
        }

        @Test
        func `mutual recursion written through the namespace is rejected`() throws {
            let namespace = try Self.enumeration("enum N { enum A { case b(N.B) }; enum B { case a(N.A) } }")
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Syntax.Recursion.validate(namespace: namespace)
            }
        }

        @Test
        func `a product with an empty factor has no values however large the others are`() throws {
            let atom = Algebra.Shape.Atom("Big")
            let polynomial = Algebra.Shape.Polynomial.product([.atom(atom), .atom(atom), .zero])
            #expect(try polynomial.cardinality(atoms: [atom: 9_223_372_036_854_775_807]) == 0)
        }

        @Test
        func `a parameter named self does not shadow the value being initialized`() throws {
            let record = try Algebra.Shape.Syntax.Record([.init("`self`", type: "Int"), .init("self_", type: "Int")])
            let initializer = try record.initializer(access: "")

            #expect(initializer.contains("self.`self` = self__"))
            #expect(initializer.contains("`self` self__: Int"))
        }

        @Test
        func `a field named as a keyword is constructed with a bare label`() throws {
            let record = try Algebra.Shape.Syntax.Record([.init("`public`", type: "Int"), .init("`inout`", type: "Int")])
            let construction = try record.constructing("T", from: .product(record.fields.map { .value($0.binding) }))

            #expect(construction == "T(public: `public`, `inout`: `inout`)")
        }
    }
#endif

#if Syntax
    extension `Derivation Repair Tests` {
        @Test(arguments: [
            ("enum T {}", "public extension NS {}", "public "),
            ("enum T {}", "package extension NS {}", "package "),
            ("internal enum T {}", "public extension NS {}", ""),
            ("private enum T {}", "public extension NS {}", ""),
            ("enum T {}", "extension NS {}", ""),
            ("enum T {}", "public struct NS {}", ""),
            ("public enum T {}", "extension NS {}", "public "),
        ])
        func `an enum takes the access of the extension that holds it`(
            _ source: String,
            _ enclosing: String,
            _ expected: String
        ) throws {
            let declaration = try Self.enumeration(source)
            let context = try #require(Parser.parse(source: enclosing).statements.first?.item.as(DeclSyntax.self))
            #expect(Algebra.Shape.Syntax.Recursion.access(of: declaration, in: [SwiftSyntax.Syntax(context)]) == expected)
        }

        @Test(arguments: [
            "indirect enum Node { case leaf(XML.Node), pair(Node, Node) }",
            "indirect enum Tree { enum Kind {}; case leaf(Tree.Kind), node(Tree, Tree) }",
            "indirect enum Tree { enum Kind {}; case leaf(Self.Kind), node(Tree, Self) }",
            "indirect enum Value<S> { case leaf(Box<S>.Value), node(Value) }",
        ])
        func `a type of the enum's name elsewhere, or nested in the enum, is not the enum`(_ source: String) throws {
            let declaration = try Self.enumeration(source)
            #expect(throws: Never.self) { try Algebra.Shape.Syntax.Recursion.validate(declaration, in: []) }
        }

        @Test(arguments: [
            "indirect enum Node { case node(NS.Node) }",
            "indirect enum Node { case node(Inner.NS.Node) }",
            "indirect enum Node { case node(Module.Outer.NS.Node) }",
            "indirect enum Node { case node(Outer.NS.Node) }",
            "indirect enum Node { case node([Node].Element) }",
            "indirect enum Node { case node(Box<Node>.Value) }",
            "indirect enum Node { case node(Node<Self>.Kind) }",
            "indirect enum Node { case node(Self?) }",
        ])
        func `the enum inside another type stays refused within its own scope`(_ source: String) throws {
            let declaration = try Self.enumeration(source)
            let context = try [Self.enumeration("enum NS {}"), Self.enumeration("enum Inner {}")].map { SwiftSyntax.Syntax($0) }
            let outer = try [Self.enumeration("enum NS {}"), Self.enumeration("enum Outer {}")].map { SwiftSyntax.Syntax($0) }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Syntax.Recursion.validate(declaration, in: source.contains("Inner") ? context : outer)
            }
        }

        @Test
        func `a parenthesized payload is the payload`() throws {
            let declaration = try Self.enumeration("indirect enum T { case node((T), ((Self))) }")
            #expect(throws: Never.self) { try Algebra.Shape.Syntax.Recursion.validate(declaration) }
        }

        @Test(arguments: ["~Copyable", "~Escapable", "~Swift.Copyable"])
        func `an enum that suppresses a capability is refused`(_ suppressed: String) throws {
            let declaration = try Self.enumeration("indirect enum T: \(suppressed) { case leaf, node(T) }")
            #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Syntax.Recursion.validate(declaration) }
        }
    }
#endif
