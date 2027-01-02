#if Modular
    public import Algebra
    public import Algebra_Modular
    import Cardinal
    public import Ordinal

    extension Algebra.Law {
        public enum Residual {}
    }

    extension Algebra.Law.Residual {
        public static func check<Residue: Algebra.Residual>(
            _: Residue.Type = Residue.self,
            over samples: [Ordinal]
        ) -> Algebra.Law.Violation<Bool>? {
            for sample in samples {
                let below = sample < Residue.capacity
                let admitted: Bool
                do throws(Algebra.Modular.Error) {
                    _ = try Algebra.Modular.Element<Residue>(sample)
                    admitted = true
                } catch {
                    admitted = false
                }
                if admitted != below {
                    return .init(law: "an element is an ordinal below the capacity", elements: [], lhs: admitted, rhs: below)
                }
            }
            return nil
        }
    }
#endif
