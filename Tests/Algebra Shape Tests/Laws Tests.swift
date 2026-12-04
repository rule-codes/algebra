#if Shape
    import Testing
    import Algebra_Shape

    private let x = Algebra.Shape.Variable("X")
    private let y = Algebra.Shape.Variable("Y")
    private let a = Algebra.Shape.Atom("A", scope: ["Example"])
    private let b = Algebra.Shape.Atom("B", scope: ["Example"])

    enum `Laws Tests` {}

    extension `Laws Tests` {
        @Suite struct Shape {
            @Test func `distribution and units round trip`() throws {
                let distribution = Algebra.Shape.Isomorphism.distribution(.atom(a), over: [.atom(b), .unit])
                for i in 0..<4 {
                    for payload in [Algebra.Shape.Value.sum(0, .atom(b, i)), .sum(1, .unit)] {
                        let value = Algebra.Shape.Value.product([.atom(a, i), payload])
                        #expect(try distribution.backward.apply(distribution.forward.apply(value)) == value)
                    }
                }
                let product = try Algebra.Shape.Isomorphism.unit(.atom(a))
                let sum = try Algebra.Shape.Isomorphism.zero(.atom(a))
                #expect(try product.forward.apply(product.backward.apply(.atom(a, 3))) == .atom(a, 3))
                #expect(try sum.forward.apply(sum.backward.apply(.atom(a, 3))) == .atom(a, 3))
            }

            @Test func `product universal property`() throws {
                let factors: [Algebra.Shape.Expression] = [.atom(a), .atom(b)]
                let first = try Algebra.Shape.Morphism.projection(factors, at: 0)
                let second = try Algebra.Shape.Morphism.projection(factors, at: 1)
                let paired = try Algebra.Shape.Morphism.pairing(from: .product(factors), [first, second])
                for i in 0..<3 {
                    for j in 0..<4 {
                        let value = Algebra.Shape.Value.product([.atom(a, i), .atom(b, j)])
                        #expect(try paired.apply(value) == value)
                        #expect(try paired.followed(by: first).apply(value) == first.apply(value))
                        #expect(try paired.followed(by: second).apply(value) == second.apply(value))
                    }
                }
            }

            @Test func `coproduct universal property`() throws {
                let alternatives: [Algebra.Shape.Expression] = [.atom(a), .atom(b)]
                let injections = try alternatives.indices.map {
                    try Algebra.Shape.Morphism.injection(alternatives, at: Ordinal(UInt($0)))
                }
                let eliminate = try Algebra.Shape.Morphism.elimination(to: .sum(alternatives), injections)
                for i in 0..<3 {
                    for (index, atom) in [a, b].enumerated() {
                        let value = Algebra.Shape.Value.atom(atom, i)
                        #expect(
                            try injections[index].followed(by: eliminate).apply(value) == .sum(index, value)
                        )
                    }
                }
            }

            @Test func `composition and identity`() throws {
                let factors: [Algebra.Shape.Expression] = [.atom(a), .atom(b)]
                let p = try Algebra.Shape.Morphism.projection(factors, at: 0)
                let i = try Algebra.Shape.Morphism.injection([.atom(a), .unit], at: 0 as Ordinal)
                let end = Algebra.Shape.Morphism.terminal(from: i.codomain)
                let value = Algebra.Shape.Value.product([.atom(a, 2), .atom(b, 7)])
                #expect(
                    try p.followed(by: i).followed(by: end).apply(value)
                        == p.followed(by: i.followed(by: end)).apply(value)
                )
                #expect(try Algebra.Shape.Morphism.identity(p.domain).followed(by: p).apply(value) == p.apply(value))
                #expect(try p.followed(by: .identity(p.codomain)).apply(value) == p.apply(value))
            }

            @Test func `checked maps reject bad types`() throws {
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Morphism.identity(.atom(a)).followed(by: .identity(.atom(b)))
                }
                #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Morphism.projection([], at: 0 as Ordinal) }
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Morphism.pairing(from: .atom(a), [.identity(.atom(b))])
                }
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Morphism.identity(.atom(a)).apply(.atom(b, 1))
                }
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Equation(.identity(.atom(a)), .identity(.atom(b)))
                }
            }

            @Test func `subproducts and permutations`() throws {
                let record = try Algebra.Shape.Record([.init("a", .atom(a)), .init("b", .atom(b))])
                #expect(try record.selections().count == 4)
                let value = Algebra.Shape.Value.product([.atom(a, 3), .atom(b, 4)])
                let permutation = try Algebra.Shape.Isomorphism.permutation(of: record, order: ["b", "a"])
                #expect(try permutation.backward.apply(permutation.forward.apply(value)) == value)
                let reversed = try permutation.forward.apply(value)
                #expect(try permutation.forward.apply(permutation.backward.apply(reversed)) == reversed)
                #expect(try record.selecting([]).projection.apply(value) == .product([]))
                #expect(throws: Algebra.Shape.Failure.self) { try record.selecting(["a", "a"]) }
                #expect(throws: Algebra.Shape.Failure.self) { try record.excluding(["missing"]) }
                #expect(throws: Algebra.Shape.Failure.self) { try record.selections(limit: 3 as Cardinal) }
            }

            @Test func `five coordinates have thirty two selections`() throws {
                let record = try Algebra.Shape.Record((0..<5).map { .init("field\($0)", .unit) })
                let selections = try record.selections()
                #expect(selections.count == 32)
                for (size, count) in [1, 5, 10, 10, 5, 1].enumerated() {
                    #expect(selections.filter { $0.indices.count == size }.count == count)
                }
            }

            @Test func `changing coordinate preserves its complement`() throws {
                let record = try Algebra.Shape.Record([.init("left", .atom(a)), .init("right", .atom(b))])
                let lens = try Algebra.Shape.Lens.coordinate("left", in: record, replacingWith: .variable(x))
                let whole = Algebra.Shape.Value.product([.atom(a, 3), .atom(b, 7)])
                #expect(try lens.get.apply(whole) == .atom(a, 3))
                #expect(
                    try lens.put.apply(.product([whole, .variable(x, 9)]))
                        == .product([.variable(x, 9), .atom(b, 7)])
                )
                #expect(throws: Algebra.Shape.Failure.self) { try lens.put.apply(.product([whole, .atom(a, 9)])) }
            }

            @Test func `lens laws`() throws {
                let record = try Algebra.Shape.Record([.init("a", .atom(a)), .init("b", .atom(b))])
                let lens = try Algebra.Shape.Lens.coordinate("a", in: record)
                for old in 0..<3 {
                    for new in 0..<3 {
                        let whole = Algebra.Shape.Value.product([.atom(a, old), .atom(b, 9)])
                        let replacement = Algebra.Shape.Value.atom(a, new)
                        let changed = try lens.put.apply(.product([whole, replacement]))
                        #expect(try lens.get.apply(changed) == replacement)
                        #expect(try lens.put.apply(.product([whole, lens.get.apply(whole)])) == whole)
                        #expect(
                            try lens.put.apply(.product([changed, .atom(a, 7)]))
                                == lens.put.apply(.product([whole, .atom(a, 7)]))
                        )
                    }
                }
            }

            @Test func `derivative counts pointed positions`() throws {
                let polynomial = Algebra.Shape.Polynomial.product([.variable(x), .variable(x), .variable(y)])
                let derivative = polynomial.derivative(withRespectTo: x)
                for n in 0..<5 {
                    for m in 0..<4 {
                        #expect(
                            try derivative.cardinality(variables: [x: Cardinal(UInt(n)), y: Cardinal(UInt(m))])
                                == Cardinal(UInt(2 * n * m))
                        )
                    }
                }
                #expect(
                    try polynomial.derivative(withRespectTo: y).derivative(withRespectTo: y).cardinality(
                        variables: [x: 3, y: 4]) == 0
                )
                #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Polynomial(.list(.variable(x))) }
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Polynomial(.exponential(domain: .variable(x), codomain: .unit))
                }
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Polynomial.product([.atom(a), .atom(b)]).cardinality(atoms: [a: Cardinal(UInt.max), b: 2])
                }
            }

            @Test func `contexts retain constructor and position`() throws {
                let tree = Algebra.Shape.Polynomial.sum([
                    .product([.atom(a)]), .product([.variable(x), .atom(b), .variable(x)]),
                ])
                let contexts = try tree.contexts(for: x)
                #expect(contexts.map(\.alternative) == [1, 1])
                #expect(contexts.map(\.position) == [0, 2])
                #expect(contexts[0].remainder == [.atom(b), .variable(x)])
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Polynomial.sum([.product([.sum([.variable(x)])])]).contexts(for: x)
                }
            }

            @Test func `variance and mapping are independent of swift`() throws {
                let mixed = Algebra.Shape.Expression.exponential(domain: .variable(x), codomain: .variable(x))
                #expect(mixed.polarity(of: x) == [.positive, .negative])
                #expect(throws: Algebra.Shape.Failure.self) { try Algebra.Shape.Mapping.derive(mixed, forward: [x]) }
                #expect(
                    try Algebra.Shape.Mapping.derive(mixed, forward: [x], backward: [x])
                        == .exponential(domain: .transform(x, .backward), codomain: .transform(x, .forward))
                )
                let twice = Algebra.Shape.Expression.exponential(
                    domain: .exponential(domain: .variable(x), codomain: .unit),
                    codomain: .unit
                )
                #expect(twice.polarity(of: x) == .positive)
                _ = try Algebra.Shape.Mapping.derive(twice, forward: [x])
                let truth = Algebra.Shape.Expression.sum([.unit, .unit])
                let doublePower = Algebra.Shape.Expression.exponential(
                    domain: .exponential(domain: .variable(x), codomain: truth),
                    codomain: truth
                )
                #expect(doublePower.polarity(of: x) == .positive)
                _ = try Algebra.Shape.Mapping.derive(doublePower, forward: [x])
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Recursion(.least, variable: x, body: doublePower)
                }
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Recursion(.greatest, variable: x, body: doublePower)
                }
                #expect(Algebra.Shape.Expression.list(.variable(x)).isTraversable)
                #expect(!mixed.isTraversable)
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Mapping.derive(.opaque(a, [x]), forward: [x])
                }
                #expect(try Algebra.Shape.Mapping.derive(.opaque(a, []), forward: [x]) == .identity)
                #expect(try Algebra.Shape.Mapping.derive(.effect(a, .atom(b)), forward: [x]) == .identity)
                #expect(
                    try Algebra.Shape.Mapping.derive(.product([.variable(x), .effect(a, .unit)]), forward: [x])
                        == .product([.transform(x, .forward), .identity])
                )
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Mapping.derive(.effect(a, .variable(x)), forward: [x])
                }
            }

            @Test func `signatures retain dependent results`() throws {
                let signature = try Algebra.Shape.Signature([
                    .init("create", input: .atom(a), output: .atom(b)),
                    .init("delete", input: .atom(b), output: .unit),
                ])
                #expect(try signature.response(to: "create") == .atom(b))
                #expect(try signature.response(to: "delete") == .unit)
                #expect(signature.request == .sum([.atom(a), .atom(b)]))
                let program = try Algebra.Shape.Recursion.free(
                    layer: signature.continuation(.variable(x)),
                    variable: x,
                    returning: .atom(a)
                )
                #expect(program.kind == .least)
                #expect(throws: Algebra.Shape.Failure.self) { try signature.response(to: "read") }
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Recursion(
                        .least,
                        variable: x,
                        body: .exponential(domain: .variable(x), codomain: .unit)
                    )
                }
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Recursion.free(layer: .variable(x), variable: x, returning: .variable(x))
                }
                let batch = try Algebra.Shape.Program.Batch(
                    ["create", "delete", "create"],
                    in: signature,
                    returning: .atom(a)
                )
                #expect(batch.outputs == .product([.atom(b), .unit, .atom(b)]))
                #expect(try Algebra.Shape.Program.monadic(signature, returning: .atom(a), variable: x) == program)
                #expect(
                    try Algebra.Shape.Program.interaction(signature, returning: .atom(a), variable: x).kind
                        == .greatest
                )
            }

            @Test func `effect order and partial records remain distinct`() throws {
                let record = try Algebra.Shape.Record([.init("a", .atom(a)), .init("b", .atom(b))])
                #expect(record.partial != record.optional)
                #expect(
                    Algebra.Shape.Construction.retaining(state: .atom(a), failure: .atom(b), value: .unit)
                        != Algebra.Shape.Construction.discarding(state: .atom(a), failure: .atom(b), value: .unit)
                )
                let partial = try Algebra.Shape.Polynomial(record.partial)
                #expect(try partial.cardinality(atoms: [a: 2, b: 3]) == 12)
                let whole = try Algebra.Shape.Polynomial(record.optional)
                #expect(try whole.cardinality(atoms: [a: 2, b: 3]) == 7)
            }

            @Test func `two frontends share one description`() throws {
                let signature = try Algebra.Shape.Signature([.init("read", input: .atom(a), output: .atom(b))])
                let interface = try Algebra.Shape.Interface(signature: signature, children: Algebra.Shape.Record([]))
                #expect(try interface.implementation.expression == signature.implementation)
                #expect(try interface.requests(children: Algebra.Shape.Record([])) == signature.request)
                #expect(throws: Algebra.Shape.Failure.self) {
                    try Algebra.Shape.Interface(signature: signature, children: Algebra.Shape.Record([.init("read", .unit)]))
                }
            }
        }
    }
#endif
