#if Syntax
    import Foundation
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Testing
    import Algebra_Shape_Syntax

    #if os(macOS) || os(Linux)
        @Test func `handwritten algebra materializes and runs as swift`() throws {
            let atom = Algebra.Shape.Atom("Number", scope: ["Study"])
            let value = Algebra.Shape.Expression.atom(atom)
            let alternatives: [Algebra.Shape.Expression] = [value, .unit]
            let distributed = alternatives.map { Algebra.Shape.Expression.product([value, $0]) }
            let interpreter = Algebra.Shape.Syntax.Interpretation(
                atoms: [atom: TypeSyntax(stringLiteral: "Int")],
                representations: [
                    .sum(alternatives): TypeSyntax(stringLiteral: "Choice"),
                    .sum(distributed): TypeSyntax(stringLiteral: "Distributed"),
                ]
            )
            var counter = 0
            func fresh(_ hint: String) -> TokenSyntax {
                counter += 1
                return .identifier("_\(hint)\(counter)")
            }
            let record = try Algebra.Shape.Record([.init("left", value), .init("right", value)])
            let projection = try Algebra.Shape.Morphism.projection([value, value], at: Ordinal(1))
            let curry = try projection.curried()
            let distribution = Algebra.Shape.Isomorphism.distribution(value, over: alternatives)
            let forward = try interpreter.expression(
                distribution.forward,
                appliedTo: ExprSyntax(stringLiteral: "(3, Choice.branch0(7))"),
                fresh: fresh
            )
            let backward = try interpreter.expression(
                distribution.backward,
                appliedTo: ExprSyntax(stringLiteral: "distributed"),
                fresh: fresh
            )
            let curried = try interpreter.expression(
                curry,
                appliedTo: ExprSyntax(stringLiteral: "3"),
                fresh: fresh
            )
            let uncurried = try interpreter.expression(
                curry.uncurried(),
                appliedTo: ExprSyntax(stringLiteral: "(3, 9)"),
                fresh: fresh
            )
            let number = ExprSyntax(stringLiteral: "4")
            let identity = Algebra.Shape.Morphism.identity(value)
            let doubling = Algebra.Shape.Morphism.generator(.init("double"), domain: value, codomain: value)
            let doubled = Algebra.Shape.Syntax.Interpretation(
                atoms: [atom: TypeSyntax(stringLiteral: "Int")],
                representations: [.sum(alternatives): TypeSyntax(stringLiteral: "Choice")],
                generators: [
                    .init("double"): ExprSyntax(stringLiteral: "{ $0 * 2 }"),
                    .init("zero"): ExprSyntax(stringLiteral: "{ (_: Void) -> Int in 0 }"),
                ]
            )
            func apply(_ map: Algebra.Shape.Morphism, _ argument: String) throws -> ExprSyntax {
                try doubled.expression(map, appliedTo: ExprSyntax(stringLiteral: argument), fresh: fresh)
            }
            let composed = try apply(doubling.followed(by: doubling), "3")
            let paired = try apply(.pairing(from: value, [identity, doubling]), "4")
            let injected = try apply(.injection(alternatives, at: Ordinal(0)), "4")
            let eliminated = try apply(
                .elimination(to: value, [doubling, .generator(.init("zero"), domain: .unit, codomain: value)]),
                "Choice.branch0(21)"
            )
            let terminated = try apply(.terminal(from: value), "\(number)")
            let evaluated = try apply(.evaluation(domain: value, codomain: value), "({ (x: Int) in x + 1 }, 4)")
            let impossible = try interpreter.expression(
                .initial(to: value),
                appliedTo: ExprSyntax(stringLiteral: "nothing"),
                fresh: fresh
            )
            let single = try interpreter.expression(
                .projection([value], at: Ordinal(0)),
                appliedTo: number,
                fresh: fresh
            )
            let source = """
                \(try interpreter.record(record, named: .identifier("Pair")))
                \(try interpreter.coproduct(alternatives, named: .identifier("Choice")))
                \(try interpreter.coproduct(distributed, named: .identifier("Distributed")))
                let pair = Pair(left: 3, right: 7)
                precondition(pair.right == 7)
                let distributed = \(forward)
                let recovered = \(backward)
                precondition(recovered.0 == 3)
                switch recovered.1 {
                case .branch0(let value): precondition(value == 7)
                case .branch1: preconditionFailure("incorrect alternative")
                }
                let function = \(curried)
                precondition(function(11) == 11)
                precondition(\(uncurried) == 9)
                precondition(\(composed) == 12)
                precondition(\(paired) == (4, 8))
                guard case .branch0(4) = \(injected) else { preconditionFailure("wrong injection") }
                precondition(\(eliminated) == 42)
                let terminal: Void = \(terminated)
                precondition(\(evaluated) == 5)
                precondition(\(single) == 4)
                func absurd(_ nothing: Never) -> Int { \(impossible) }
                """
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
            let diagnostic = String(
                decoding: output.fileHandleForReading.readDataToEndOfFile(),
                as: UTF8.self
            )
            process.waitUntilExit()
            #expect(
                process.terminationStatus == 0,
                "Generated interpretation failed: \(diagnostic)\n\(source)"
            )
        }
    #endif

    @Test func `interpretation requires explicit representations`() throws {
        let interpreter = Algebra.Shape.Syntax.Interpretation()
        #expect(throws: Algebra.Shape.Failure.self) { try interpreter.type(.atom(.init("Unknown"))) }
        #expect(throws: Algebra.Shape.Failure.self) { try interpreter.type(.sum([.unit, .unit])) }
        #expect(throws: Algebra.Shape.Failure.self) { try interpreter.type(.effect(.init("Async"), .unit)) }
    }

    @Test func `interpreting a generator needs its supplied function`() throws {
        let atom = Algebra.Shape.Atom("Number")
        let interpreter = Algebra.Shape.Syntax.Interpretation(atoms: [atom: TypeSyntax(stringLiteral: "Int")])
        let map = Algebra.Shape.Morphism.generator(.init("double"), domain: .atom(atom), codomain: .atom(atom))
        #expect(throws: Algebra.Shape.Failure.self) {
            try interpreter.expression(map, appliedTo: ExprSyntax(stringLiteral: "1")) { .identifier($0) }
        }
    }

    @Test func `product interpretation follows maps and retains representation`() throws {
        let record = try Algebra.Shape.Syntax.Record([
            .init("first", type: "Int"), .init("second", type: "String"),
        ])
        let whole = record.projecting("source")
        let lens = try Algebra.Shape.Lens.coordinate("second", in: record.algebra)
        #expect(try whole.applying(lens.get).expression == "source.second")
        let update = try Algebra.Shape.Syntax.Interpretation.Product.product([whole, .value("replacement")])
            .applying(lens.put)
        #expect(
            try record.constructing("Pair", from: update)
                == "Pair(first: source.first, second: replacement)"
        )
        let selection = try record.algebra.selecting(["second", "first"])
        #expect(try whole.applying(selection.projection).expression == "(source.second, source.first)")
        let empty = try record.algebra.selecting([])
        #expect(try whole.applying(empty.projection).expression == "()")
        #expect(throws: Algebra.Shape.Failure.self) {
            try Algebra.Shape.Syntax.Interpretation.Product.product([]).applying(lens.get)
        }
        #expect(throws: Algebra.Shape.Failure.self) { try record.constructing("Pair", from: .product([])) }
        let renamed = Algebra.Shape.Syntax.Record(record.algebra) {
            .init("_" + $0.name, type: "Opaque", label: $0.name)
        }
        #expect(try renamed.selecting(["second"]).fields.map(\.name) == ["_second"])
        #expect(
            try renamed.selecting(["second"]).algebra == selection.record.excluding(["first"]).record
        )
    }
#endif
