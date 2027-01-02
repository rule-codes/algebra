#if Modular
    public import Algebra
    public import struct Cardinal.Cardinal

    extension Algebra {

        public protocol Residual: SendableMetatype {

            static var capacity: Cardinal { get }
        }
    }
#endif
