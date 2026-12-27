#if Shape || Syntax
    import Standard_Library_Extensions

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
        }
    }

    extension Algebra.Shape.Morphism {
        public static func identity(_ type: Algebra.Shape.Expression) -> Self { Self(type, type, .identity) }
        public static func generator(_ name: Algebra.Shape.Atom, domain: Algebra.Shape.Expression, codomain: Algebra.Shape.Expression) -> Self {
            Self(domain, codomain, .generator(name))
        }
        public static func distribution(
            _ factor: Algebra.Shape.Expression,
            over alternatives: [Algebra.Shape.Expression]
        ) -> Self {
            Self(
                .product([factor, .sum(alternatives)]),
                .sum(alternatives.map { .product([factor, $0]) }),
                .distribution
            )
        }
        public static func factorization(
            _ factor: Algebra.Shape.Expression,
            from alternatives: [Algebra.Shape.Expression]
        ) -> Self {
            Self(
                .sum(alternatives.map { .product([factor, $0]) }),
                .product([factor, .sum(alternatives)]),
                .factorization
            )
        }
        public func followed(by next: Self) throws(Algebra.Shape.Failure) -> Self {
            guard codomain == next.domain else {
                throw Algebra.Shape.Failure("composition requires matching intermediate types")
            }
            return Self(domain, next.codomain, .composition(self, next))
        }
        public static func projection(_ factors: [Algebra.Shape.Expression], at position: Ordinal) throws(Algebra.Shape.Failure) -> Self {
            try projection(factors, index: Int(exactly: position) ?? factors.endIndex)
        }
        static func projection(_ factors: [Algebra.Shape.Expression], index: Int) throws(Algebra.Shape.Failure) -> Self {
            guard let factor = factors.element(at: index) else {
                throw Algebra.Shape.Failure("projection index is outside the product")
            }
            return Self(.product(factors), factor, .projection(index))
        }
        public static func pairing(from domain: Algebra.Shape.Expression, _ maps: [Self]) throws(Algebra.Shape.Failure) -> Self {
            guard maps.allSatisfy({ $0.domain == domain }) else {
                throw Algebra.Shape.Failure("pairing requires a common domain")
            }
            return Self(domain, .product(maps.map { $0.codomain }), .pairing(maps))
        }
        public static func injection(_ alternatives: [Algebra.Shape.Expression], at position: Ordinal) throws(Algebra.Shape.Failure) -> Self {
            guard let index = Int(exactly: position), let alternative = alternatives.element(at: index) else {
                throw Algebra.Shape.Failure("injection index is outside the coproduct")
            }
            return Self(alternative, .sum(alternatives), .injection(index))
        }
        public static func elimination(to codomain: Algebra.Shape.Expression, _ maps: [Self]) throws(Algebra.Shape.Failure) -> Self {
            guard maps.allSatisfy({ $0.codomain == codomain }) else {
                throw Algebra.Shape.Failure("elimination requires a common codomain")
            }
            return Self(.sum(maps.map { $0.domain }), codomain, .elimination(maps))
        }
        public static func terminal(from domain: Algebra.Shape.Expression) -> Self {
            Self(domain, .unit, .terminal)
        }
        public static func initial(to codomain: Algebra.Shape.Expression) -> Self {
            Self(.zero, codomain, .initial)
        }
        public static func evaluation(domain: Algebra.Shape.Expression, codomain: Algebra.Shape.Expression) -> Self {
            Self(
                .product([.exponential(domain: domain, codomain: codomain), domain]),
                codomain,
                .evaluation
            )
        }
        public func curried() throws(Algebra.Shape.Failure) -> Self {
            guard case .product(let factors) = domain, factors.count == 2 else {
                throw Algebra.Shape.Failure("currying requires a binary product domain")
            }
            return Self(
                factors[0],
                .exponential(domain: factors[1], codomain: codomain),
                .curry(self)
            )
        }
        public func uncurried() throws(Algebra.Shape.Failure) -> Self {
            guard case .exponential(let input, let output) = codomain else {
                throw Algebra.Shape.Failure("uncurrying requires an exponential codomain")
            }
            return Self(.product([domain, input]), output, .uncurry(self))
        }
    }

    extension Algebra.Shape.Morphism {
        public func apply(_ value: Algebra.Shape.Value) throws(Algebra.Shape.Failure) -> Algebra.Shape.Value {
            guard value.inhabits(domain) else {
                throw Algebra.Shape.Failure("value does not inhabit the map's domain")
            }
            guard let image = try image(of: value) else {
                throw Algebra.Shape.Failure("function interpretation requires a model of exponentials")
            }
            return image
        }

        private func image(of value: Algebra.Shape.Value) throws(Algebra.Shape.Failure) -> Algebra.Shape.Value? {
            switch (term, value) {
            case (.identity, _): return value
            case (.composition(let first, let second), _): return try second.apply(first.apply(value))
            case (.projection(let index), .product(let values)): return values.element(at: index)

            case (.pairing(let maps), _):
                return .product(try maps.map { map throws(Algebra.Shape.Failure) in try map.apply(value) })

            case (.injection(let index), _): return .sum(index, value)
            case (.elimination(let maps), .sum(let index, let payload)): return try maps.element(at: index)?.apply(payload)
            case (.terminal, _): return .unit

            case (.distribution, .product(let values)):
                if let factor = values.first, case .sum(let index, let payload)? = values.last {
                    return .sum(index, .product([factor, payload]))
                }

            case (.factorization, .sum(let index, .product(let values))):
                if let factor = values.first, let payload = values.last {
                    return .product([factor, .sum(index, payload)])
                }

            case (.generator, _): throw Algebra.Shape.Failure("a generator requires a supplied interpretation")
            default: break
            }
            return nil
        }
    }

    extension Algebra.Shape.Morphism: Swift.Hashable {}
#endif
