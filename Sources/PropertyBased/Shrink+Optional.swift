extension Shrink {
    public struct WithNil<S: Sequence>: Sequence {
        @usableFromInline let sequence: S?

        public init(_ sequence: S?) {
            self.sequence = sequence
        }
    }
}

extension Shrink.WithNil {
    public typealias Element = S.Element?

    public func makeIterator() -> Iterator {
        return Iterator(iterator: sequence?.makeIterator())
    }
}
