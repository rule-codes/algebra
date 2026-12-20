#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra_Shape
    import Benchmark
    import Testing

    extension Allocations {
        static func shaped<Value>(_ make: () throws(Algebra.Shape.Failure) -> Value) -> Value? {
            do { return try make() } catch { return nil }
        }

        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeFields: [Algebra.Shape.Record.Field] = [Algebra.Shape.Record.Field("a", .unit), Algebra.Shape.Record.Field("b", .atom(Algebra.Shape.Atom("b")))]
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeRecord: Algebra.Shape.Record? = Self.shaped { () throws(Algebra.Shape.Failure) in try Algebra.Shape.Record(Self.shapeFields) }
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeChildren: Algebra.Shape.Record? = Self.shaped { () throws(Algebra.Shape.Failure) in try Algebra.Shape.Record([Algebra.Shape.Record.Field("c", .unit)]) }
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeFamily: Algebra.Shape.Family? = Self.shapeRecord.map(Algebra.Shape.Family.init)
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeOperations: [Algebra.Shape.Operation] = [Algebra.Shape.Operation("get", input: .unit, output: .atom(Algebra.Shape.Atom("b")))]
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeSignature: Algebra.Shape.Signature? = Self.shaped { () throws(Algebra.Shape.Failure) in try Algebra.Shape.Signature(Self.shapeOperations) }
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeInterface: Algebra.Shape.Interface? = Self.shapeSignature.flatMap { signature in
            Self.shapeChildren.flatMap { children in Self.shaped { () throws(Algebra.Shape.Failure) in try Algebra.Shape.Interface(signature: signature, children: children) } }
        }
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeBatch: Algebra.Shape.Program.Batch? = Self.shapeSignature.flatMap { signature in
            Self.shaped { () throws(Algebra.Shape.Failure) in try Algebra.Shape.Program.Batch(Self.shapeNames, in: signature, returning: .unit) }
        }
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeNames: [Swift.String] = ["get"]
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeLabels: [Swift.String] = ["b", "a"]
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeLabel: Swift.String = "a"
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeOperation: Swift.String = "get"
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeType: Algebra.Shape.Expression = Algebra.Shape.Expression.unit
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeFree: Algebra.Shape.Variable = Algebra.Shape.Variable("x")
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeIdentity: Algebra.Shape.Morphism = Algebra.Shape.Morphism.identity(.unit)
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeMaps: [Algebra.Shape.Morphism] = [Self.shapeIdentity]
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeEquations: [Algebra.Shape.Equation] = []
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let shapeLimit: Cardinal = Cardinal(UInt(16))

        @Test
        func `Algebra.Shape.Morphism.elimination(to:_:) builds its term`() {
            // CEILING: A morphism holds its term and its types, a tree of heap values.
            Self.record("Algebra.Shape.Morphism.elimination(to:_:)", expected: 3) {
                do { Benchmark.consume(try Algebra.Shape.Morphism.elimination(to: Self.shapeType, Self.shapeMaps)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Morphism.followed(by:) builds its term`() {
            // CEILING: The composition term is an indirect case that holds both morphisms, one heap value.
            Self.record("Algebra.Shape.Morphism.followed(by:)", expected: 1) {
                do { Benchmark.consume(try Self.shapeIdentity.followed(by: Self.shapeIdentity)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Morphism.pairing(from:_:) builds its term`() {
            // CEILING: A morphism holds its term and its types, a tree of heap values.
            Self.record("Algebra.Shape.Morphism.pairing(from:_:)", expected: 3) {
                do { Benchmark.consume(try Algebra.Shape.Morphism.pairing(from: Self.shapeType, Self.shapeMaps)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Record.eliminator(returning:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Record.eliminator(returning:)", expected: 4) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(record.eliminator(returning: Self.shapeType))
            }
        }

        @Test
        func `Algebra.Shape.Record.replacement builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Record.replacement", expected: 2) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(record.replacement)
            }
        }

        @Test
        func `Algebra.Shape.Record.transformations builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Record.transformations", expected: 4) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(record.transformations)
            }
        }

        @Test
        func `Algebra.Shape.Record.indices builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Record.indices", expected: 2) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(record.indices)
            }
        }

        @Test
        func `Algebra.Shape.Record.context(at:) selects the other fields`() {
            // CEILING: The labels of the other fields are collected, then selected. A selection holds a record, its indices and a projection morphism, each built from arrays and indirect cases.
            Self.record("Algebra.Shape.Record.context(at:)", expected: 30) {
                guard
                    let record = Self.shapeRecord
                else { return }
                do { Benchmark.consume(try record.context(at: Self.shapeLabel)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Record.expression builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Record.expression", expected: 2) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(record.expression)
            }
        }

        @Test
        func `Algebra.Shape.Record.alternatives builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Record.alternatives", expected: 2) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(record.alternatives)
            }
        }

        @Test
        func `Algebra.Shape.Record.partial builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Record.partial", expected: 6) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(record.partial)
            }
        }

        @Test
        func `Algebra.Shape.Record.optional builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Record.optional", expected: 4) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(record.optional)
            }
        }

        @Test
        func `Algebra.Shape.Record.endomorphism builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Record.endomorphism", expected: 5) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(record.endomorphism)
            }
        }

        @Test
        func `Algebra.Shape.Record.selecting(_:) builds its selection`() {
            // CEILING: The labels are checked through a set and found through a dictionary. A selection holds a record, its indices and a projection morphism, each built from arrays and indirect cases.
            Self.record("Algebra.Shape.Record.selecting(_:)", expected: 17) {
                guard
                    let record = Self.shapeRecord
                else { return }
                do { Benchmark.consume(try record.selecting(Self.shapeLabels)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Record.excluding(_:) builds its selection`() {
            // CEILING: The excluded labels are selected first to check them, then the others. A selection holds a record, its indices and a projection morphism, each built from arrays and indirect cases.
            Self.record("Algebra.Shape.Record.excluding(_:)", expected: 24) {
                guard
                    let record = Self.shapeRecord
                else { return }
                do { Benchmark.consume(try record.excluding(Self.shapeLabels)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Record.selections(limit:) builds every selection`() {
            // CEILING: The result holds one selection per subset of the fields. A selection holds a record, its indices and a projection morphism, each built from arrays and indirect cases.
            Self.record("Algebra.Shape.Record.selections(limit:)", expected: 59) {
                guard
                    let record = Self.shapeRecord
                else { return }
                do { Benchmark.consume(try record.selections(limit: Self.shapeLimit)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Family.init(_:) keeps its fibers`() {
            Self.record("Algebra.Shape.Family.init(_:)", expected: 0) {
                guard
                    let record = Self.shapeRecord
                else { return }
                Benchmark.consume(Algebra.Shape.Family(record))
            }
        }

        @Test
        func `Algebra.Shape.Family.sum builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Family.sum", expected: 2) {
                guard
                    let family = Self.shapeFamily
                else { return }
                Benchmark.consume(family.sum)
            }
        }

        @Test
        func `Algebra.Shape.Family.product builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Family.product", expected: 2) {
                guard
                    let family = Self.shapeFamily
                else { return }
                Benchmark.consume(family.product)
            }
        }

        @Test
        func `Algebra.Shape.Family.fiber(at:) finds its fiber`() {
            Self.record("Algebra.Shape.Family.fiber(at:)", expected: 0) {
                guard
                    let family = Self.shapeFamily
                else { return }
                do { Benchmark.consume(try family.fiber(at: Self.shapeLabel)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Interface.init(signature:children:) checks its names`() {
            // CEILING: The operation names are put in a set and the child names in an array to check that they are distinct.
            Self.record("Algebra.Shape.Interface.init(signature:children:)", expected: 3) {
                guard
                    let signature = Self.shapeSignature,
                    let children = Self.shapeChildren
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Interface(signature: signature, children: children)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Interface.implementation builds its record`() {
            // CEILING: The result is a new record; its field array and the expression of each operation are heap values.
            Self.record("Algebra.Shape.Interface.implementation", expected: 3) {
                guard
                    let interface = Self.shapeInterface
                else { return }
                do { Benchmark.consume(try interface.implementation) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Interface.requests(children:) builds its expression`() {
            // CEILING: The request record is built first, then its sum; each array and indirect case is one heap value.
            Self.record("Algebra.Shape.Interface.requests(children:)", expected: 6) {
                guard
                    let children = Self.shapeChildren,
                    let interface = Self.shapeInterface
                else { return }
                do { Benchmark.consume(try interface.requests(children: children)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Interface.record(requesting:) builds its record`() {
            // CEILING: The names of both records are compared as arrays, and the result is a new record with its field array.
            Self.record("Algebra.Shape.Interface.record(requesting:)", expected: 4) {
                guard
                    let children = Self.shapeChildren,
                    let interface = Self.shapeInterface
                else { return }
                do { Benchmark.consume(try interface.record(requesting: children)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Isomorphism.permutation(of:order:) builds both selections`() {
            // CEILING: Both directions are a selection of the record. A selection holds a record, its indices and a projection morphism, each built from arrays and indirect cases.
            Self.record("Algebra.Shape.Isomorphism.permutation(of:order:)", expected: 35) {
                guard
                    let record = Self.shapeRecord
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Isomorphism.permutation(of: record, order: Self.shapeLabels)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Lens.coordinate(_:in:replacingWith:) builds both morphisms`() {
            // CEILING: A lens holds a get and a put morphism; each is built from projections, a tree of heap values.
            Self.record("Algebra.Shape.Lens.coordinate(_:in:replacingWith:)", expected: 18) {
                guard
                    let record = Self.shapeRecord
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Lens.coordinate(Self.shapeLabel, in: record, replacingWith: nil)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Program.Batch.init(_:in:returning:) finds its operations`() {
            // CEILING: The operations are found through a dictionary by name and kept in a new array.
            Self.record("Algebra.Shape.Program.Batch.init(_:in:returning:)", expected: 3) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Program.Batch(Self.shapeNames, in: signature, returning: Self.shapeType)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Program.Batch.inputs builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Program.Batch.inputs", expected: 2) {
                guard
                    let batch = Self.shapeBatch
                else { return }
                Benchmark.consume(batch.inputs)
            }
        }

        @Test
        func `Algebra.Shape.Program.Batch.outputs builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Program.Batch.outputs", expected: 2) {
                guard
                    let batch = Self.shapeBatch
                else { return }
                Benchmark.consume(batch.outputs)
            }
        }

        @Test
        func `Algebra.Shape.Program.Batch.expression builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Program.Batch.expression", expected: 7) {
                guard
                    let batch = Self.shapeBatch
                else { return }
                Benchmark.consume(batch.expression)
            }
        }

        @Test
        func `Algebra.Shape.Program.monadic(_:returning:variable:) builds its recursion`() {
            // CEILING: The variables of each operation are collected to check them, and the result is an expression tree.
            Self.record("Algebra.Shape.Program.monadic(_:returning:variable:)", expected: 8) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Program.monadic(signature, returning: Self.shapeType, variable: Self.shapeFree)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Program.interaction(_:returning:variable:) builds its recursion`() {
            // CEILING: The monadic program is built first, then wrapped in a greatest fixed point; each is an expression tree.
            Self.record("Algebra.Shape.Program.interaction(_:returning:variable:)", expected: 11) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Program.interaction(signature, returning: Self.shapeType, variable: Self.shapeFree)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Signature.implementation builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Signature.implementation", expected: 3) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                Benchmark.consume(signature.implementation)
            }
        }

        @Test
        func `Algebra.Shape.Signature.request builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Signature.request", expected: 2) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                Benchmark.consume(signature.request)
            }
        }

        @Test
        func `Algebra.Shape.Signature.exchanges builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Signature.exchanges", expected: 4) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                Benchmark.consume(signature.exchanges)
            }
        }

        @Test
        func `Algebra.Shape.Signature.requests builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Signature.requests", expected: 3) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                Benchmark.consume(signature.requests)
            }
        }

        @Test
        func `Algebra.Shape.Signature.response(to:) finds its operation`() {
            Self.record("Algebra.Shape.Signature.response(to:)", expected: 0) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                do { Benchmark.consume(try signature.response(to: Self.shapeOperation)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Signature.continuation(_:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Signature.continuation(_:)", expected: 5) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                Benchmark.consume(signature.continuation(Self.shapeType))
            }
        }

        @Test
        func `Algebra.Shape.Signature.machine(state:) builds its expression`() {
            // CEILING: The result is an expression tree; each indirect case and each array is one heap value.
            Self.record("Algebra.Shape.Signature.machine(state:)", expected: 5) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                Benchmark.consume(signature.machine(state: Self.shapeType))
            }
        }

        @Test
        func `Algebra.Shape.Theory.init(signature:equations:) keeps its parts`() {
            Self.record("Algebra.Shape.Theory.init(signature:equations:)", expected: 0) {
                guard
                    let signature = Self.shapeSignature
                else { return }
                Benchmark.consume(Algebra.Shape.Theory(signature: signature, equations: Self.shapeEquations))
            }
        }
    }
#endif
