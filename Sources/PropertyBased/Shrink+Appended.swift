extension Shrink {
    public struct Appended<First: Sequence, Second: Sequence>: Sequence where First.Element == Second.Element {
        public let first: First?
        public let second: Second?

        @inlinable public init(first: First?, second: Second?) {
            self.first = first
            self.second = second
        }
    }
}

extension Shrink.Appended {
    public typealias Element = First.Element

    @inlinable public func makeIterator() -> Iterator {
        return Iterator(first, second)
    }
}

extension Sequence {
    @inlinable
    public func append<Other: Sequence>(_ other: Other?) -> Shrink.Appended<Self, Other>
    where Other.Element == Element {
        Shrink.Appended(first: self, second: other)
    }
}
