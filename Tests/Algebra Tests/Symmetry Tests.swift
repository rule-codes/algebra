#if Symmetry
    import Algebra
    import Symmetry
    import Testing

    enum `Symmetry Tests` {}

    extension `Symmetry Tests` {
        @Suite struct `Phase and Rotation are groups` {}
    }

    extension `Symmetry Tests`.`Phase and Rotation are groups` {

        typealias Rotation = Symmetry.Rotation<2, Double>

        static func matrix(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Rotation {
            var m = InlineArray<2, InlineArray<2, Double>>(repeating: InlineArray<2, Double>(repeating: 0))
            m[0][0] = a
            m[0][1] = b
            m[1][0] = c
            m[1][1] = d
            return Rotation(matrix: m)
        }

        @Test
        func `Rotation's group laws need a rotation, and nothing checks it`() {
            let scaled = Rotation(cos: 2, sin: 0)
            #expect(scaled.concatenating(scaled.inverted) == Self.matrix(4, 0, 0, 4))
            let reflection = Self.matrix(1, 0, 0, -1)
            let quarter = Rotation(.quarter)
            #expect(reflection.concatenating(quarter) != quarter.concatenating(reflection))
        }

        @Test
        func `The phase group adds quarter turns modulo four with zero as its identity`() {
            let group = Symmetry.Phase.group
            #expect(group.identity == .zero)
            for a in Symmetry.Phase.allCases {
                for b in Symmetry.Phase.allCases {
                    #expect(group.combining(a, b).rawValue == (a.rawValue + b.rawValue) % 4)
                }
            }
        }

        @Test
        func `Next, previous and opposite add one, three and two quarter turns, and not is opposite`() {
            for phase in Symmetry.Phase.allCases {
                #expect(phase.next.rawValue == (phase.rawValue + 1) % 4)
                #expect(phase.previous.rawValue == (phase.rawValue + 3) % 4)
                #expect(phase.opposite.rawValue == (phase.rawValue + 2) % 4)
                #expect(!phase == phase.opposite)
            }
        }

        @Test
        func `The rotation group multiplies matrices and inverts by transposing`() {
            let group = Rotation.group
            let quarter = Rotation(cos: 0, sin: 1)
            #expect(group.identity == .identity)
            #expect(group.combining(quarter, quarter) == Self.matrix(-1, 0, 0, -1))
            #expect(group.inverting(quarter) == Self.matrix(0, 1, -1, 0))
            #expect(group.combining(quarter, group.inverting(quarter)) == .identity)
        }

        @Test
        func `A transpose is the inverse only of an orthogonal matrix, and nothing renormalizes`() {
            let group = Rotation.group
            let scaled = Rotation(cos: 2, sin: 0)
            #expect(group.combining(scaled, scaled) == Self.matrix(4, 0, 0, 4))
            #expect(group.combining(scaled, group.inverting(scaled)) != .identity)
        }

        @Test
        func `The abelian claim on the symmetry groups is not checked`() {
            let upper = Self.matrix(1, 1, 0, 1)
            let lower = Self.matrix(1, 0, 1, 1)
            #expect(Algebra.Law.Commutativity.check(of: Rotation.group.combining, over: [upper, lower]) != nil)
        }
    }

    extension `Symmetry Tests`.`Phase and Rotation are groups` {
        @Test
        func `a phase composes by adding quarter turns and its inverse undoes it`() {
            for a in Symmetry.Phase.allCases {
                #expect(a.composed(with: a.inverse) == .zero)
                for b in Symmetry.Phase.allCases {
                    #expect(a.composed(with: b).rawValue == (a.rawValue + b.rawValue) % 4)
                }
            }
        }

        @Test
        func `a rotation concatenated with its inverted rotation is the identity`() {
            let quarter = Symmetry.Rotation<2, Double>(cos: 0, sin: 1)
            #expect(quarter.concatenating(quarter.inverted) == .identity)
            #expect(quarter.concatenating(quarter) != .identity)
        }
    }
#endif
