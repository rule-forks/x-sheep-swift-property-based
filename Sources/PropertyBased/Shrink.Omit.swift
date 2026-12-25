extension Shrink {
    public struct Omit<Seq: RemovableCollection>: Sequence {
        let collection: Seq
        let isActive: Bool
    }
}

extension Shrink.Omit {
    public func makeIterator() -> Iterator {
        Iterator(collection: collection, index: isActive ? collection.startIndex : collection.endIndex)
    }
}
