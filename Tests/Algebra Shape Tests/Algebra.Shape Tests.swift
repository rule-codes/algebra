#if Shape || Syntax
    import Testing
    import Algebra_Shape

    enum `Algebra.Shape Tests` {}

    extension `Algebra.Shape Tests` {
        @Suite struct `Shapes reject what they cannot represent` {}
    }

    extension `Algebra.Shape Tests`.`Shapes reject what they cannot represent` {

        static let x = Algebra.Shape.Variable("X")
        static let y = Algebra.Shape.Variable("Y")
        static let a = Algebra.Shape.Atom("A", scope: ["Example"])
        static let b = Algebra.Shape.Atom("B", scope: ["Example"])

        @Test
        func `A morphism is built only with matching domain and codomain`() throws {
            let first = Algebra.Shape.Morphism.identity(.atom(Self.a))
            let second = Algebra.Shape.Morphism.identity(.atom(Self.b))
            #expect(throws: Algebra.Shape.Failure.self) { try first.followed(by: second) }
            #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Morphism.pairing(from: .atom(Self.a), [second]) }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Morphism.elimination(to: .atom(Self.a), [first, second])
            }
            #expect(throws: Algebra.Shape.Failure.self) { try first.curried() }
            #expect(throws: Algebra.Shape.Failure.self) { try first.uncurried() }
            #expect(throws: Algebra.Shape.Failure.self) { try first.apply(.atom(Self.b, 0)) }
        }

        @Test
        func `Applying a map cannot run generators, evaluation, currying or the initial map`() throws {
            let value = Algebra.Shape.Value.atom(Self.a, 1)
            let generator = Algebra.Shape.Morphism.generator(Self.b, domain: .atom(Self.a), codomain: .atom(Self.a))
            #expect(throws: Algebra.Shape.Failure.self) { try generator.apply(value) }

            let evaluation = Algebra.Shape.Morphism.evaluation(domain: .atom(Self.a), codomain: .atom(Self.a))
            #expect(throws: Algebra.Shape.Failure.self) { try evaluation.apply(.product([.unit, value])) }

            let pair = try Algebra.Shape.Morphism.projection([.atom(Self.a), .atom(Self.a)], at: 0)
            let curried = try pair.curried()
            #expect(throws: Algebra.Shape.Failure.self) { try curried.apply(value) }
            #expect(throws: Algebra.Shape.Failure.self) { try curried.uncurried().apply(.product([value, value])) }

            let initial = Algebra.Shape.Morphism.initial(to: .atom(Self.a))
            #expect(throws: Algebra.Shape.Failure.self) { try initial.apply(value) }
        }

        @Test
        func `A value inhabits an atom or variable by identity and ignores its witness index`() {
            #expect(Algebra.Shape.Value.atom(Self.a, 0).inhabits(.atom(Self.a)))
            #expect(Algebra.Shape.Value.atom(Self.a, 99).inhabits(.atom(Self.a)))
            #expect(!Algebra.Shape.Value.atom(Self.a, 0).inhabits(.atom(Self.b)))
            #expect(!Algebra.Shape.Value.atom(Self.a, 0).inhabits(.atom(.init("A"))))
            #expect(Algebra.Shape.Value.variable(Self.x, 7).inhabits(.variable(Self.x)))
            #expect(!Algebra.Shape.Value.variable(Self.x, 7).inhabits(.variable(Self.y)))
        }

        @Test
        func `Records and signatures reject duplicate names, and an interface rejects an operation named as a child`() throws {
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Record([.init("a", .unit), .init("a", .atom(Self.a))])
            }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Signature([
                    .init("read", input: .unit, output: .unit), .init("read", input: .atom(Self.a), output: .unit),
                ])
            }
            let signature = try Algebra.Shape.Signature([.init("read", input: .atom(Self.a), output: .atom(Self.b))])
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Interface(signature: signature, children: Algebra.Shape.Record([.init("read", .unit)]))
            }
        }

        @Test
        func `An interface takes child requests only in the declared order of its children`() throws {
            let signature = try Algebra.Shape.Signature([.init("read", input: .atom(Self.a), output: .atom(Self.b))])
            let children = try Algebra.Shape.Record([.init("left", .unit), .init("right", .unit)])
            let interface = try Algebra.Shape.Interface(signature: signature, children: children)
            let ordered = try Algebra.Shape.Record([.init("left", .atom(Self.a)), .init("right", .atom(Self.b))])
            let swapped = try Algebra.Shape.Record([.init("right", .atom(Self.b)), .init("left", .atom(Self.a))])
            #expect(try interface.record(requesting: ordered).fields.map(\.name) == ["read", "left", "right"])
            #expect(throws: Algebra.Shape.Failure.self) { try interface.record(requesting: swapped) }
        }

        @Test
        func `Selecting keeps the requested order and excluding keeps the record order`() throws {
            let record = try Algebra.Shape.Record([
                .init("a", .atom(Self.a)), .init("b", .atom(Self.b)), .init("c", .unit),
            ])
            #expect(try record.selecting(["c", "a"]).record.fields.map(\.name) == ["c", "a"])
            #expect(try record.selecting(["c", "a"]).indices == [2, 0])
            #expect(try record.excluding(["b"]).record.fields.map(\.name) == ["a", "c"])
            #expect(throws: Algebra.Shape.Failure.self) { try record.selecting(["d"]) }
            #expect(throws: Algebra.Shape.Failure.self) { try record.selecting(["a", "a"]) }
            #expect(throws: Algebra.Shape.Failure.self) { try record.excluding(["d"]) }
        }

        @Test
        func `Selections enumerate every subproduct and throw before the family passes the limit`() throws {
            let record = try Algebra.Shape.Record((0..<3).map { .init("field\($0)", .unit) })
            #expect(try record.selections(limit: 8 as Cardinal).count == 8)
            #expect(throws: Algebra.Shape.Failure.self) { try record.selections(limit: 7 as Cardinal) }
        }

        @Test
        func `Polarity flips under a function's domain and is unknown inside an effect or opaque constructor`() {
            let x = Self.x
            #expect(Algebra.Shape.Expression.exponential(domain: .variable(x), codomain: .unit).polarity(of: x) == .negative)
            #expect(Algebra.Shape.Expression.effect(Self.a, .variable(x)).polarity(of: x) == .unknown)
            #expect(Algebra.Shape.Expression.opaque(Self.a, [x]).polarity(of: x) == .unknown)
            #expect(Algebra.Shape.Expression.effect(Self.a, .variable(Self.y)).polarity(of: x) == [])
        }

        @Test
        func `Deriving a mapping needs covariant occurrences forward and contravariant ones backward`() throws {
            let x = Self.x
            let argument = Algebra.Shape.Expression.exponential(domain: .variable(x), codomain: .unit)
            #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Mapping.derive(argument, forward: [x]) }
            #expect(
                try Algebra.Shape.Mapping.derive(argument, forward: [], backward: [x])
                    == .exponential(domain: .transform(x, .backward), codomain: .identity)
            )
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Mapping.derive(.variable(x), forward: [], backward: [x])
            }
        }

        @Test
        func `Deriving a mapping throws on an effect or opaque constructor that holds any variable, even one not mapped`() {
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Mapping.derive(.effect(Self.a, .variable(Self.y)), forward: [Self.x])
            }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Mapping.derive(.opaque(Self.a, [Self.y]), forward: [Self.x])
            }
        }

        @Test
        func `A recursion accepts only a strictly positive body`() throws {
            let x = Self.x
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Recursion(.least, variable: x, body: .exponential(domain: .variable(x), codomain: .unit))
            }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Recursion(.greatest, variable: x, body: .effect(Self.a, .variable(x)))
            }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Recursion(.least, variable: x, body: .opaque(Self.a, [x]))
            }
            #expect(
                try Algebra.Shape.Recursion(.least, variable: x, body: .exponential(domain: .unit, codomain: .variable(x)))
                    .kind == .least
            )
        }

        @Test
        func `Free is the least fixed point of result plus layer and cofree the greatest of result times layer`() throws {
            let x = Self.x
            let layer = Algebra.Shape.Expression.product([.variable(x), .variable(x)])
            let free = try Algebra.Shape.Recursion.free(layer: layer, variable: x, returning: .atom(Self.a))
            #expect(free.kind == .least)
            #expect(free.body == .sum([.atom(Self.a), layer]))
            let cofree = try Algebra.Shape.Recursion.cofree(layer: layer, variable: x, observing: .atom(Self.a))
            #expect(cofree.kind == .greatest)
            #expect(cofree.body == .product([.atom(Self.a), layer]))
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Recursion.cofree(layer: layer, variable: x, observing: .variable(x))
            }
        }

        @Test
        func `A monadic program rejects an operation that mentions its bound variable, and an interaction adds one more step`() throws {
            let x = Self.x
            let capturing = try Algebra.Shape.Signature([.init("read", input: .variable(x), output: .unit)])
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Program.monadic(capturing, returning: .unit, variable: x)
            }
            let signature = try Algebra.Shape.Signature([.init("read", input: .atom(Self.a), output: .atom(Self.b))])
            let finite = try Algebra.Shape.Program.monadic(signature, returning: .unit, variable: x)
            #expect(finite.body == .sum([.unit, signature.continuation(.variable(x))]))
            let interaction = try Algebra.Shape.Program.interaction(signature, returning: .unit, variable: x)
            #expect(interaction.kind == .greatest)
            #expect(interaction.body == .sum([finite.body, .variable(x)]))
        }

        @Test
        func `Substitution passes through an effect and throws on an opaque constructor only when it binds one of its variables`() throws {
            let x = Self.x
            #expect(
                try Algebra.Shape.Expression.effect(Self.a, .variable(x)).substituting([x: .unit])
                    == .effect(Self.a, .unit)
            )
            let opaque = Algebra.Shape.Expression.opaque(Self.a, [x])
            #expect(throws: Algebra.Shape.Failure.self) { try opaque.substituting([x: .unit]) }
            #expect(try opaque.substituting([Self.y: .unit]) == opaque)
        }

        @Test
        func `Cardinality throws for a sort with no count and for a count past Int`() throws {
            let pair = Algebra.Shape.Polynomial.product([.atom(Self.a), .variable(Self.x)])
            #expect(try pair.cardinality(atoms: [Self.a: 3], variables: [Self.x: 4]) == 12)
            #expect(throws: Algebra.Shape.Failure.self) { try pair.cardinality(atoms: [Self.a: 3]) }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Polynomial.sum([.atom(Self.a), .atom(Self.a)])
                    .cardinality(atoms: [Self.a: Cardinal(UInt(Int.max))])
            }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Polynomial.atom(Self.a).cardinality(atoms: [Self.a: Cardinal(UInt.max)])
            }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Polynomial.variable(Self.x).cardinality(variables: [Self.x: Cardinal(UInt(Int.max) + 1)])
            }
            #expect(try Algebra.Shape.Polynomial.atom(Self.a).cardinality(atoms: [Self.a: Cardinal(UInt(Int.max))]) == Cardinal(UInt(Int.max)))
        }

        @Test
        func `Direct contexts need a sum of products`() {
            let x = Self.x
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Polynomial.product([.variable(x)]).contexts(for: x)
            }
            #expect(throws: Algebra.Shape.Failure.self) {
                try Algebra.Shape.Polynomial.sum([.variable(x)]).contexts(for: x)
            }
        }

        @Test
        func `A retaining construction keeps the state on failure and a discarding one loses it`() {
            let state = Algebra.Shape.Expression.atom(Self.a)
            let failure = Algebra.Shape.Expression.atom(Self.b)
            #expect(
                Algebra.Shape.Construction.retaining(state: state, failure: failure, value: .unit)
                    == .exponential(domain: state, codomain: .product([.sum([failure, .unit]), state]))
            )
            #expect(
                Algebra.Shape.Construction.discarding(state: state, failure: failure, value: .unit)
                    == .exponential(domain: state, codomain: .sum([failure, .product([.unit, state])]))
            )
        }
    }
#endif
