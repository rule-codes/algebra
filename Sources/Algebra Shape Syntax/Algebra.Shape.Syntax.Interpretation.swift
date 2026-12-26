#if Syntax
    public import SwiftSyntax
    import SwiftSyntaxBuilder
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public struct Interpretation {
            public let atoms: [Algebra.Shape.Atom: TypeSyntax]
            public let variables: [Algebra.Shape.Variable: TypeSyntax]
            public let representations: [Algebra.Shape.Expression: TypeSyntax]
            public let generators: [Algebra.Shape.Atom: ExprSyntax]

            public init(
                atoms: [Algebra.Shape.Atom: TypeSyntax] = [:],
                variables: [Algebra.Shape.Variable: TypeSyntax] = [:],
                representations: [Algebra.Shape.Expression: TypeSyntax] = [:],
                generators: [Algebra.Shape.Atom: ExprSyntax] = [:]
            ) {
                self.atoms = atoms
                self.variables = variables
                self.representations = representations
                self.generators = generators
            }
        }
    }

    extension Algebra.Shape.Syntax.Interpretation {
        public func type(_ expression: Algebra.Shape.Expression) throws(Algebra.Shape.Failure) -> TypeSyntax {
            if let supplied = representations[expression] {
                switch expression {
                case .sum, .effect, .opaque: return supplied

                default:
                    throw Algebra.Shape.Failure(
                        "structural representations are fixed by this interpreter; bind atoms or nominal sums instead"
                    )
                }
            }
            let result: String
            switch expression {
            case .zero: result = "Swift.Never"
            case .unit: result = "Swift.Void"

            case .atom(let atom):
                guard let value = atoms[atom] else {
                    throw Algebra.Shape.Failure("no Swift representation for atom `\(atom.name)`")
                }
                return value

            case .variable(let variable):
                guard let value = variables[variable] else {
                    throw Algebra.Shape.Failure("no Swift representation for variable `\(variable.name)`")
                }
                return value

            case .product(let factors):
                let elements = try factors.map { factor throws(Algebra.Shape.Failure) in try type(factor).trimmedDescription }
                result =
                    elements.count == 1 ? elements[0] : "(" + elements.joined(separator: ", ") + ")"

            case .exponential(let domain, let codomain):
                result = "(\(try parameter(domain))) -> \(try type(codomain))"

            case .list(let element): result = "[\(try type(element))]"

            case .sum:
                throw Algebra.Shape.Failure("a Swift coproduct requires an explicit nominal representation")

            case .effect, .opaque:
                throw Algebra.Shape.Failure("this constructor requires an explicit Swift representation")
            }
            return TypeSyntax(stringLiteral: result)
        }

        public func record(
            _ record: Algebra.Shape.Record,
            named name: TokenSyntax,
            access: String = "",
            escaping: Set<String> = []
        ) throws(Algebra.Shape.Failure) -> DeclSyntax {
            guard escaping.isSubset(of: Set(record.fields.map(\.name))) else {
                throw Algebra.Shape.Failure("escaping policy names an unknown field")
            }
            let representation = try Algebra.Shape.Syntax.Record(
                record.fields.map { field throws(Algebra.Shape.Failure) in
                    let syntax = try type(field.type)
                    return .init(
                        field.name,
                        type: syntax.trimmedDescription,
                        argument: (Self.isFunction(syntax) || escaping.contains(field.name) ? "@escaping " : "")
                            + syntax.trimmedDescription
                    )
                }
            )
            return DeclSyntax(
                stringLiteral: """
                    \(access)struct \(name.trimmedDescription) {
                    \(representation.declarations(access: access).joined(separator: "\n"))
                    \(try representation.initializer(access: access))
                    }
                    """
            )
        }

        public func coproduct(
            _ alternatives: [Algebra.Shape.Expression],
            named name: TokenSyntax,
            access: String = ""
        ) throws(Algebra.Shape.Failure) -> DeclSyntax {
            let cases = try alternatives.enumerated().map { alternative throws(Algebra.Shape.Failure) in
                "case branch\(alternative.offset)(\(try type(alternative.element)))"
            }
            return DeclSyntax(
                stringLiteral:
                    "\(access)enum \(name.trimmedDescription) {\n\(cases.joined(separator: "\n"))\n}"
            )
        }

        public func expression(
            _ map: Algebra.Shape.Morphism,
            appliedTo value: ExprSyntax,
            fresh: (String) -> TokenSyntax
        ) throws(Algebra.Shape.Failure) -> ExprSyntax {
            let argument = fresh("value").text
            let body = try body(map, value: argument, fresh: fresh)
            return ExprSyntax(
                stringLiteral:
                    "({ (\(argument): \(try parameter(map.domain))) -> \(try type(map.codomain)) in \(body) })(\(value))"
            )
        }

        private func parameter(_ expression: Algebra.Shape.Expression) throws(Algebra.Shape.Failure) -> String {
            let syntax = try type(expression)
            return (Self.isFunction(syntax) ? "@escaping " : "") + syntax.description
        }

        private static func isFunction(_ type: TypeSyntax) -> Bool {
            if type.is(FunctionTypeSyntax.self) { return true }
            if let attributed = type.as(AttributedTypeSyntax.self) { return isFunction(attributed.baseType) }
            guard let tuple = type.as(TupleTypeSyntax.self), tuple.elements.count == 1,
                let element = tuple.elements.first, element.firstName == nil
            else { return false }
            return isFunction(element.type)
        }

        private func call(
            _ map: Algebra.Shape.Morphism,
            _ value: String,
            fresh: (String) -> TokenSyntax
        ) throws(Algebra.Shape.Failure) -> String {
            try expression(map, appliedTo: ExprSyntax(stringLiteral: value), fresh: fresh)
                .trimmedDescription
        }

        private func body(
            _ map: Algebra.Shape.Morphism,
            value: String,
            fresh: (String) -> TokenSyntax
        ) throws(Algebra.Shape.Failure) -> String {
            func tuple(_ values: [String]) -> String {
                values.count == 1 ? values[0] : "(" + values.joined(separator: ", ") + ")"
            }
            switch map.term {
            case .identity: return "return \(value)"

            case .composition(let first, let second):
                return "return \(try call(second, call(first, value, fresh: fresh), fresh: fresh))"

            case .projection(let index):
                guard case .product(let factors) = map.domain else {
                    throw Algebra.Shape.Failure("invalid product representation")
                }
                return "return \(factors.count == 1 ? value : "\(value).\(index)")"

            case .pairing(let maps):
                return "return \(tuple(try maps.map { map throws(Algebra.Shape.Failure) in try call(map, value, fresh: fresh) }))"

            case .injection(let index): return "return .branch\(index)(\(value))"

            case .elimination(let maps):
                let branches = try maps.enumerated().map { index, branch throws(Algebra.Shape.Failure) in
                    let payload = fresh("payload").text
                    return
                        "case .branch\(index)(let \(payload)): return \(try call(branch, payload, fresh: fresh))"
                }
                return "switch \(value) { \(branches.joined(separator: "\n")) }"

            case .terminal: return "return ()"
            case .initial: return "switch \(value) {}"
            case .evaluation: return "return \(value).0(\(value).1)"

            case .curry(let uncurried):
                let argument = fresh("argument").text
                var signature = argument
                if case .exponential(let input, _) = map.codomain, Self.isFunction(try type(input)) {
                    signature = "(\(argument): \(try parameter(input)))"
                }
                return
                    "return { \(signature) in \(try call(uncurried, "(\(value), \(argument))", fresh: fresh)) }"

            case .uncurry(let curried):
                return "return (\(try call(curried, "\(value).0", fresh: fresh)))(\(value).1)"

            case .generator(let atom):
                guard let function = generators[atom] else {
                    throw Algebra.Shape.Failure("no Swift interpretation for generator `\(atom.name)`")
                }
                return "return (\(function))(\(value))"

            case .distribution:
                guard case .sum(let alternatives) = map.codomain else {
                    throw Algebra.Shape.Failure("invalid distribution")
                }
                let branches = alternatives.indices.map { index in
                    let payload = fresh("payload").text
                    return
                        "case .branch\(index)(let \(payload)): return .branch\(index)((\(value).0, \(payload)))"
                }
                return "switch \(value).1 { \(branches.joined(separator: "\n")) }"

            case .factorization:
                guard case .sum(let alternatives) = map.domain else {
                    throw Algebra.Shape.Failure("invalid factorization")
                }
                let branches = alternatives.indices.map { index in
                    let payload = fresh("payload").text
                    return
                        "case .branch\(index)(let \(payload)): return (\(payload).0, .branch\(index)(\(payload).1))"
                }
                return "switch \(value) { \(branches.joined(separator: "\n")) }"
            }
        }
    }

    extension Algebra.Shape.Syntax.Interpretation: Swift.Sendable {}

    extension Algebra.Shape.Syntax.Interpretation: Swift.Equatable {}
    extension Algebra.Shape.Syntax.Interpretation: Swift.Hashable {}
#endif
