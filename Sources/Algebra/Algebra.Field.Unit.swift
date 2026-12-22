extension Algebra.Field {

    @frozen
    public struct Unit {

        public let element: Element

        public let inverse: Element

        @usableFromInline
        internal init(element: Element, inverse: Element) {
            self.element = element
            self.inverse = inverse
        }
    }
}

extension Algebra.Field.Unit: Swift.Sendable where Element: Swift.Sendable {}
extension Algebra.Field.Unit: Swift.Equatable where Element: Swift.Equatable {}
extension Algebra.Field.Unit: Swift.Hashable where Element: Swift.Hashable {}
