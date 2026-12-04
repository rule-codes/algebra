#if Modular
    public import Algebra
    public import Ordinal
    public import struct Tagged.Tagged

    extension Algebra.Modular {

        public enum Error: Swift::Error, Hashable, Sendable {

            case bounds(Ordinal)

            case arithmetic
        }
    }

    extension Tagged where Tag: Algebra.Residual, Underlying == Ordinal {
        @available(*, deprecated, renamed: "Algebra.Modular.Error")
        public typealias Error = Algebra.Modular.Error
    }
#endif
