extension Shrink.Omit {

    public struct Iterator: IteratorProtocol {
        let collection: Seq
        var index: Seq.Index
    }
}

extension Shrink.Omit.Iterator {
    public mutating func next() -> Seq? {
        guard index != collection.endIndex else { return nil }
        defer { index = collection.index(after: index) }

        var newCollection = collection
        newCollection.remove(at: index)
        return newCollection
    }
}
