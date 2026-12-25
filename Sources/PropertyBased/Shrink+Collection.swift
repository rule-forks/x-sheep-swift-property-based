public protocol RemovableCollection<Element>: Collection {
    @discardableResult
    @inlinable mutating func remove(at i: Index) -> Element
}

extension Dictionary: RemovableCollection {}
extension Set: RemovableCollection {}
extension Array: RemovableCollection {}

extension Shrink {

    public static func omitSingleElement<Base: RemovableCollection>(
        from collection: Base,
        lowerBound: Int = 0
    )
        -> Shrink.Omit<Base>
    {
        return Omit(collection: collection, isActive: collection.count > lowerBound)
    }
}
