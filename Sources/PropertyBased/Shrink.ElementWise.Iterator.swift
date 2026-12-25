extension Shrink.ElementWise {

    public struct Iterator: IteratorProtocol {
        @usableFromInline let old: Input
        @usableFromInline var current: Input

        @usableFromInline let itemShrink: (Item) -> ShrinkSequence
        @usableFromInline var currentShrink: ShrinkSequence.Iterator?

        @usableFromInline var index: Input.Index?

        public mutating func next() -> Element? {
            guard index != old.endIndex else { return nil }

            while true {
                if let index, let newItem = currentShrink?.next() {
                    current[index] = newItem
                    return current
                }

                let following: Input.Index
                if let index {
                    following = old.index(after: index)
                    current[index] = old[index]
                } else {
                    following = old.startIndex
                }
                index = following

                if following == old.endIndex {
                    currentShrink = nil
                    return nil
                }

                currentShrink = itemShrink(current[following]).makeIterator()
            }
        }
    }
}
