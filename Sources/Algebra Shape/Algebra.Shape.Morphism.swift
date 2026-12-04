#if Shape
    extension Algebra.Shape {
        public struct Morphism: Equatable, Sendable {
            public let domain: Expression
            public let codomain: Expression
            public let term: Term

            private init(_ domain: Expression, _ codomain: Expression, _ term: Term) {
                self.domain = domain
                self.codomain = codomain
                self.term = term
            }

            public static func identity(_ type: Expression) -> Self { Self(type, type, .identity) }
            public static func generator(_ name: Atom, domain: Expression, codomain: Expression) -> Self {
                Self(domain, codomain, .generator(name))
            }
            public static func distribution(
                _ factor: Expression,
                over alternatives: [Expression]
            ) -> Self {
                Self(
                    .product([factor, .sum(alternatives)]),
                    .sum(alternatives.map { .product([factor, $0]) }),
                    .distribution
                )
            }
            public static func factorization(
                _ factor: Expression,
                from alternatives: [Expression]
            ) -> Self {
                Self(
                    .sum(alternatives.map { .product([factor, $0]) }),
                    .product([factor, .sum(alternatives)]),
                    .factorization
                )
            }
            public func followed(by next: Self) throws(Failure) -> Self {
                guard codomain == next.domain else {
                    throw Failure("composition requires matching intermediate types")
                }
                return Self(domain, next.codomain, .composition(self, next))
            }
            public static func projection(_ factors: [Expression], at position: Ordinal) throws(Failure) -> Self {
                guard let index = Int(exactly: position), factors.indices.contains(index) else {
                    throw Failure("projection index is outside the product")
                }
                return Self(.product(factors), factors[index], .projection(index))
            }
            @available(*, deprecated, message: "rewrite: projection($0, at: try Ordinal($1))")
            @_disfavoredOverload
            public static func projection(_ factors: [Expression], at index: Int) throws(Failure) -> Self {
                guard let position = Ordinal(exactly: index) else {
                    throw Failure("projection index is outside the product")
                }
                return try projection(factors, at: position)
            }
            public static func pairing(from domain: Expression, _ maps: [Self]) throws(Failure) -> Self {
                guard maps.allSatisfy({ $0.domain == domain }) else {
                    throw Failure("pairing requires a common domain")
                }
                return Self(domain, .product(maps.map { $0.codomain }), .pairing(maps))
            }
            public static func injection(_ alternatives: [Expression], at position: Ordinal) throws(Failure) -> Self {
                guard let index = Int(exactly: position), alternatives.indices.contains(index) else {
                    throw Failure("injection index is outside the coproduct")
                }
                return Self(alternatives[index], .sum(alternatives), .injection(index))
            }
            @available(*, deprecated, message: "rewrite: injection($0, at: try Ordinal($1))")
            @_disfavoredOverload
            public static func injection(_ alternatives: [Expression], at index: Int) throws(Failure) -> Self {
                guard let position = Ordinal(exactly: index) else {
                    throw Failure("injection index is outside the coproduct")
                }
                return try injection(alternatives, at: position)
            }
            public static func elimination(to codomain: Expression, _ maps: [Self]) throws(Failure) -> Self {
                guard maps.allSatisfy({ $0.codomain == codomain }) else {
                    throw Failure("elimination requires a common codomain")
                }
                return Self(.sum(maps.map { $0.domain }), codomain, .elimination(maps))
            }
            public static func terminal(from domain: Expression) -> Self {
                Self(domain, .unit, .terminal)
            }
            public static func initial(to codomain: Expression) -> Self {
                Self(.zero, codomain, .initial)
            }
            public static func evaluation(domain: Expression, codomain: Expression) -> Self {
                Self(
                    .product([.exponential(domain: domain, codomain: codomain), domain]),
                    codomain,
                    .evaluation
                )
            }
            public func curried() throws(Failure) -> Self {
                guard case .product(let factors) = domain, factors.count == 2 else {
                    throw Failure("currying requires a binary product domain")
                }
                return Self(
                    factors[0],
                    .exponential(domain: factors[1], codomain: codomain),
                    .curry(self)
                )
            }
            public func uncurried() throws(Failure) -> Self {
                guard case .exponential(let input, let output) = codomain else {
                    throw Failure("uncurrying requires an exponential codomain")
                }
                return Self(.product([domain, input]), output, .uncurry(self))
            }
        }
    }

    extension Algebra.Shape.Morphism {
        public func apply(_ value: Algebra.Shape.Value) throws(Algebra.Shape.Failure) -> Algebra.Shape.Value {
            guard value.inhabits(domain) else {
                throw Algebra.Shape.Failure("value does not inhabit the map's domain")
            }
            switch term {
            case .identity: return value
            case .composition(let first, let second): return try second.apply(first.apply(value))

            case .projection(let index):
                guard case .product(let values) = value else { throw Algebra.Shape.Failure("expected product") }
                return values[index]

            case .pairing(let maps): return .product(try maps.map { (map) throws(Algebra.Shape.Failure) in try map.apply(value) })
            case .injection(let index): return .sum(index, value)

            case .elimination(let maps):
                guard case .sum(let index, let payload) = value else {
                    throw Algebra.Shape.Failure("expected sum")
                }
                return try maps[index].apply(payload)

            case .terminal: return .unit
            case .initial: throw Algebra.Shape.Failure("the empty type has no values")

            case .distribution:
                guard case .product(let values) = value, case .sum(let index, let payload) = values[1]
                else { throw Algebra.Shape.Failure("expected distributive product") }
                return .sum(index, .product([values[0], payload]))

            case .factorization:
                guard case .sum(let index, let payload) = value, case .product(let values) = payload
                else { throw Algebra.Shape.Failure("expected distributive sum") }
                return .product([values[0], .sum(index, values[1])])

            case .generator: throw Algebra.Shape.Failure("a generator requires a supplied interpretation")

            case .evaluation, .curry, .uncurry:
                throw Algebra.Shape.Failure("function interpretation requires a model of exponentials")
            }
        }
    }
#endif
