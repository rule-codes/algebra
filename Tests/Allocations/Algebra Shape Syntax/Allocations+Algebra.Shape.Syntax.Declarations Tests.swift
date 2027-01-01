#if (os(macOS) || os(Linux)) && !DEBUG
    import Algebra_Shape_Syntax
    import Benchmark
    import SwiftSyntax
    import SwiftSyntaxBuilder
    import Testing

    extension Allocations {
        static func syntaxed<Value>(_ make: () throws(Algebra.Shape.Failure) -> Value) -> Value? {
            do { return try make() } catch { return nil }
        }

        static let syntaxName: Swift.String = "a"
        static let syntaxType: TypeSyntax = "A"
        static let syntaxTuple: Algebra.Shape.Syntax.Expression = Algebra.Shape.Syntax.Expression.array(.parameter(Self.syntaxName))
        static let syntaxParameters: Swift.Set<Swift.String> = ["A"]
        static let syntaxReplacing: [Swift.String: Swift.String] = [Self.syntaxName: "Int"]
        static let syntaxInterpretation: Algebra.Shape.Syntax.Interpretation = Algebra.Shape.Syntax.Interpretation()
        static let syntaxAlternatives: [Algebra.Shape.Expression] = [.unit, .zero]
        static let syntaxToken: TokenSyntax = TokenSyntax.identifier("Choice")
        static let syntaxAccess: Swift.String = ""
        static let syntaxUnit: Algebra.Shape.Expression = Algebra.Shape.Expression.unit
        static let syntaxMorphism: Algebra.Shape.Morphism = Algebra.Shape.Morphism.identity(.unit)
        static let syntaxValue: ExprSyntax = "x"
        static let syntaxStruct: StructDeclSyntax? = StructDeclSyntax(DeclSyntax("struct Box<A>: Equatable { var a: A }"))
        static let syntaxEnum: EnumDeclSyntax? = EnumDeclSyntax(DeclSyntax("enum List { case empty\n case node(Int, List) }"))
        static let syntaxNamespace: EnumDeclSyntax? = EnumDeclSyntax(DeclSyntax("enum Namespace { enum List { case empty\n case node(Int, List) } }"))
        static let syntaxCase: EnumCaseElementSyntax? = Self.syntaxEnum.flatMap { Algebra.Shape.Syntax.Recursion.elements(of: $0).last }
        static let syntaxListType: TypeSyntax = "List"
        static let syntaxArity: Cardinal = 1
        static let syntaxVariable: Algebra.Shape.Variable = Algebra.Shape.Variable("X")
        static let syntaxMappings: [Algebra.Shape.Syntax.Mapping.Parameter] = [Algebra.Shape.Syntax.Mapping.Parameter("B")]
        static let syntaxMethod: Swift.String = "map"
        static let syntaxConformance: Swift.String = "Equatable"
        static let syntaxFields: [Algebra.Shape.Syntax.Record.Field] = [
            Algebra.Shape.Syntax.Record.Field("a", type: "Int"), Algebra.Shape.Syntax.Record.Field("b", type: "String", initial: "\"\""),
        ]
        static let syntaxRecord: Algebra.Shape.Syntax.Record? = Self.syntaxed { () throws(Algebra.Shape.Failure) in try Algebra.Shape.Syntax.Record(Self.syntaxFields) }
        static let syntaxAlgebraRecord: Algebra.Shape.Record? = Self.syntaxRecord?.algebra
        static let syntaxLabels: [Swift.String] = ["b"]
        static let syntaxEscaping: Swift.Set<Swift.String> = []
        static let syntaxProperty: Algebra.Shape.Syntax.Properties.Field? = Self.syntaxStruct.flatMap { Algebra.Shape.Syntax.Properties($0).fields.first }
        static let syntaxProduct: Algebra.Shape.Syntax.Interpretation.Product? = Self.syntaxRecord?.projecting(Self.syntaxName)
        static let syntaxPrelude: Swift.String = ""

        @Test
        func `Algebra.Shape.Syntax.Expression.init(_:parameters:) reads its type`() {
            // CEILING: The type syntax is read through SwiftSyntax nodes, and the result is an indirect case.
            Self.record("Algebra.Shape.Syntax.Expression.init(_:parameters:)", expected: 3) {
                Benchmark.consume(Algebra.Shape.Syntax.Expression(Self.syntaxType, parameters: Self.syntaxParameters))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Expression.references(in:parameters:) visits its type`() {
            // CEILING: The syntax visitor is a class instance, and the names it finds are kept in a set.
            Self.record("Algebra.Shape.Syntax.Expression.references(in:parameters:)", expected: 2) {
                Benchmark.consume(Algebra.Shape.Syntax.Expression.references(in: Self.syntaxType, parameters: Self.syntaxParameters))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Expression.spelling(replacing:) writes its text`() {
            Self.record("Algebra.Shape.Syntax.Expression.spelling(replacing:)", expected: 0) {
                Benchmark.consume(Self.syntaxTuple.spelling(replacing: Self.syntaxReplacing))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Interpretation.coproduct(_:named:access:) writes its declaration`() {
            // CEILING: The result is Swift text parsed into a syntax tree; each syntax node is a heap value.
            Self.record("Algebra.Shape.Syntax.Interpretation.coproduct(_:named:access:)", expected: 88) {
                do { Benchmark.consume(try Self.syntaxInterpretation.coproduct(Self.syntaxAlternatives, named: Self.syntaxToken, access: Self.syntaxAccess)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Interpretation.expression(_:appliedTo:fresh:) writes its expression`() {
            // CEILING: The result is Swift text parsed into a syntax tree; each syntax node is a heap value.
            Self.record("Algebra.Shape.Syntax.Interpretation.expression(_:appliedTo:fresh:)", expected: 62) {
                do { Benchmark.consume(try Self.syntaxInterpretation.expression(Self.syntaxMorphism, appliedTo: Self.syntaxValue, fresh: { _ in Self.syntaxToken })) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Interpretation.type(_:) writes its type`() {
            // CEILING: The result is Swift text parsed into a syntax tree; each syntax node is a heap value.
            Self.record("Algebra.Shape.Syntax.Interpretation.type(_:)", expected: 17) {
                do { Benchmark.consume(try Self.syntaxInterpretation.type(Self.syntaxUnit)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Interpretation.record(_:named:access:escaping:) writes its declaration`() {
            // CEILING: The result is Swift text parsed into a syntax tree; each syntax node is a heap value.
            Self.record("Algebra.Shape.Syntax.Interpretation.record(_:named:access:escaping:)", expected: 5) {
                guard
                    let algebra = Self.syntaxAlgebraRecord
                else { return }
                do { Benchmark.consume(try Self.syntaxInterpretation.record(algebra, named: Self.syntaxToken, access: Self.syntaxAccess, escaping: Self.syntaxEscaping)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Product.init(_:arity:memberwise:) reads its declaration`() {
            // CEILING: The properties of the declaration are read through SwiftSyntax nodes and kept in arrays; its inheritance and the aliases and nested types of its members are read to refuse what a mapping cannot carry.
            Self.record("Algebra.Shape.Syntax.Product.init(_:arity:memberwise:)", expected: 8) {
                guard
                    let declaration = Self.syntaxStruct
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Syntax.Product(declaration, arity: Self.syntaxArity)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Recursion.isRecursive(_:in:) visits its type`() {
            // CEILING: The type and the enumeration are read through SwiftSyntax nodes, and the names found are kept in a set.
            Self.record("Algebra.Shape.Syntax.Recursion.isRecursive(_:in:)", expected: 28) {
                guard
                    let enumeration = Self.syntaxEnum
                else { return }
                Benchmark.consume(Algebra.Shape.Syntax.Recursion.isRecursive(Self.syntaxListType, in: enumeration))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Recursion.parameters(of:) collects its parameters`() {
            // CEILING: The parameters are copied into a new array.
            Self.record("Algebra.Shape.Syntax.Recursion.parameters(of:)", expected: 1) {
                guard
                    let element = Self.syntaxCase
                else { return }
                Benchmark.consume(Algebra.Shape.Syntax.Recursion.parameters(of: element))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Recursion.polynomial(of:variable:) builds its polynomial`() {
            // CEILING: The enumeration is validated (conditional cases, duplicate names, aliases of itself), then each case and parameter is read through SwiftSyntax nodes into a polynomial tree.
            Self.record("Algebra.Shape.Syntax.Recursion.polynomial(of:variable:)", expected: 243) {
                guard
                    let enumeration = Self.syntaxEnum
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Syntax.Recursion.polynomial(of: enumeration, variable: Self.syntaxVariable)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Recursion.access(of:) reads its modifiers`() {
            Self.record("Algebra.Shape.Syntax.Recursion.access(of:in:)", expected: 0) {
                guard
                    let enumeration = Self.syntaxEnum
                else { return }
                Benchmark.consume(Algebra.Shape.Syntax.Recursion.access(of: enumeration))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Recursion.validate(namespace:) checks its enumerations`() {
            // CEILING: A graph of references between the enumerations is built from SwiftSyntax nodes, in dictionaries and sets.
            Self.record("Algebra.Shape.Syntax.Recursion.validate(namespace:)", expected: 24) {
                guard
                    let namespace = Self.syntaxNamespace
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Syntax.Recursion.validate(namespace: namespace)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Conformance.contains(_:in:) reads its inheritance`() {
            // CEILING: SwiftSyntax reaches the inheritance clause through its syntax tree; each node it reads is a heap value.
            Self.record("Algebra.Shape.Syntax.Conformance.contains(_:in:)", expected: 37) {
                guard
                    let declaration = Self.syntaxStruct
                else { return }
                Benchmark.consume(Algebra.Shape.Syntax.Conformance.contains(Self.syntaxConformance, in: declaration))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Mapping.members(of:method:parameters:) writes its members`() {
            // CEILING: The declaration is read as a product first, its tokens are collected to name the generic parameter apart, and each property is visited for the struct itself; the result is Swift text parsed into syntax nodes.
            Self.record("Algebra.Shape.Syntax.Mapping.members(of:method:parameters:)", expected: 24) {
                guard
                    let declaration = Self.syntaxStruct
                else { return }
                do { Benchmark.consume(try Algebra.Shape.Syntax.Mapping.members(of: declaration, method: Self.syntaxMethod, parameters: Self.syntaxMappings)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Properties.Field.isMutable reads its keyword`() {
            Self.record("Algebra.Shape.Syntax.Properties.Field.isMutable", expected: 0) {
                guard
                    let property = Self.syntaxProperty
                else { return }
                Benchmark.consume(property.isMutable)
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Properties.Field.initial reads its initializer`() {
            Self.record("Algebra.Shape.Syntax.Properties.Field.initial", expected: 0) {
                guard
                    let property = Self.syntaxProperty
                else { return }
                Benchmark.consume(property.initial)
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.init(_:) builds its algebra record`() {
            // CEILING: The fields are mapped into the field array of the algebra record, each with an atom that holds its scope.
            Self.record("Algebra.Shape.Syntax.Record.init(_:)", expected: 3) {
                do { Benchmark.consume(try Algebra.Shape.Syntax.Record(Self.syntaxFields)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.init(_:representation:) maps its fields`() {
            // CEILING: The fields of the algebra record are mapped into a new array.
            Self.record("Algebra.Shape.Syntax.Record.init(_:representation:)", expected: 1) {
                guard
                    let algebra = Self.syntaxAlgebraRecord
                else { return }
                Benchmark.consume(Algebra.Shape.Syntax.Record(algebra, representation: { Algebra.Shape.Syntax.Record.Field($0.name, type: Self.syntaxName) }))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.selecting(_:) builds its selection`() {
            // CEILING: The selection of the algebra record is built first, and the fields are mapped into a new array.
            Self.record("Algebra.Shape.Syntax.Record.selecting(_:)", expected: 15) {
                guard
                    let record = Self.syntaxRecord
                else { return }
                do { Benchmark.consume(try record.selecting(Self.syntaxLabels)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.spelling writes its text`() {
            // CEILING: The result is a string.
            Self.record("Algebra.Shape.Syntax.Record.spelling", expected: 1) {
                guard
                    let record = Self.syntaxRecord
                else { return }
                Benchmark.consume(record.spelling)
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.unpacking(_:) builds its product`() {
            // CEILING: The result is a product of one string per field, in a new array.
            Self.record("Algebra.Shape.Syntax.Record.unpacking(_:)", expected: 4) {
                guard
                    let record = Self.syntaxRecord
                else { return }
                Benchmark.consume(record.unpacking(Self.syntaxName))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.declarations(access:) writes its declarations`() {
            // CEILING: The result is written as strings, and the field array is mapped into a new array.
            Self.record("Algebra.Shape.Syntax.Record.declarations(access:)", expected: 2) {
                guard
                    let record = Self.syntaxRecord
                else { return }
                Benchmark.consume(record.declarations(access: Self.syntaxAccess))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.parameters writes its text`() {
            // CEILING: The result is written as strings, and the field array is mapped into a new array.
            Self.record("Algebra.Shape.Syntax.Record.parameters", expected: 2) {
                guard
                    let record = Self.syntaxRecord
                else { return }
                Benchmark.consume(record.parameters)
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.initializer(access:parameters:prelude:) writes its text`() {
            // CEILING: The result is written as strings, and the field array is mapped into a new array.
            Self.record("Algebra.Shape.Syntax.Record.initializer(access:parameters:prelude:)", expected: 7) {
                guard
                    let record = Self.syntaxRecord
                else { return }
                do { Benchmark.consume(try record.initializer(access: Self.syntaxAccess, parameters: nil, prelude: Self.syntaxPrelude)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.projecting(_:) writes its text`() {
            // CEILING: The result is a product of one string per field, in a new array.
            Self.record("Algebra.Shape.Syntax.Record.projecting(_:)", expected: 4) {
                guard
                    let record = Self.syntaxRecord
                else { return }
                Benchmark.consume(record.projecting(Self.syntaxName))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Record.constructing(_:from:) writes its text`() {
            // CEILING: The result is written as strings from each field that is not already settled, in an array that grows.
            Self.record("Algebra.Shape.Syntax.Record.constructing(_:from:)", expected: 4) {
                guard
                    let record = Self.syntaxRecord,
                    let product = Self.syntaxProduct
                else { return }
                do { Benchmark.consume(try record.constructing(Self.syntaxName, from: product)) } catch {}
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Expression.Coordinate.init(label:type:) keeps its parts`() {
            Self.record("Algebra.Shape.Syntax.Expression.Coordinate.init(label:type:)", expected: 0) {
                Benchmark.consume(Algebra.Shape.Syntax.Expression.Coordinate(label: Self.syntaxName, type: Self.syntaxTuple))
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Expression.diagnostic reads its cases`() {
            Self.record("Algebra.Shape.Syntax.Expression.diagnostic", expected: 0) {
                Benchmark.consume(Self.syntaxTuple.diagnostic)
            }
        }

        @Test
        func `Algebra.Shape.Syntax.Member.resolving(_:in:) reads its declaration`() {
            Self.record("Algebra.Shape.Syntax.Member.resolving(_:in:)", expected: 0) {
                guard let declaration = Self.syntaxStruct else { return }
                do { Benchmark.consume(try Algebra.Shape.Syntax.Member.resolving(Self.syntaxType, in: declaration)) } catch {}
            }
        }
    }
#endif
