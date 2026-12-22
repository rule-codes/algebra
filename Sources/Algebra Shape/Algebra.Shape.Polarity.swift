#if Shape || Syntax
    public import Algebra

    extension Algebra.Shape {
        public struct Polarity: OptionSet, Hashable, Sendable {
            public let rawValue: Int
            public init(rawValue: Int) { self.rawValue = rawValue }
        }
    }

    extension Algebra.Shape.Polarity {
        public static let positive = Self(rawValue: 1)
        public static let negative = Self(rawValue: 2)
        public static let unknown = Self(rawValue: 4)
    }

    extension Algebra.Shape.Polarity {
        public var reversed: Self {
            var result: Self = []
            if contains(.positive) { result.insert(.negative) }
            if contains(.negative) { result.insert(.positive) }
            if contains(.unknown) { result.insert(.unknown) }
            return result
        }
    }
#endif
