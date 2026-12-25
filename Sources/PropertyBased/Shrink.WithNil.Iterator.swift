extension Shrink.WithNil {

    public struct Iterator: IteratorProtocol {
        @usableFromInline var iterator: S.Iterator?

        public mutating func next() -> Element? {
            guard var iterator else { return .none }

            if let element = iterator.next() {
                self.iterator = iterator
                return .some(element)
            }

            self.iterator = nil
            return .some(nil)
        }
    }
}
