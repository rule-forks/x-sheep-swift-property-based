extension Shrink.Appended {

    public struct Iterator: IteratorProtocol {
        @usableFromInline var first: First.Iterator?
        @usableFromInline var second: Second.Iterator?

        @inlinable init(_ first: First?, _ second: Second?) {
            self.first = first?.makeIterator()
            self.second = second?.makeIterator()
        }

        public mutating func next() -> Element? {
            return first?.next() ?? second?.next()
        }
    }
}
