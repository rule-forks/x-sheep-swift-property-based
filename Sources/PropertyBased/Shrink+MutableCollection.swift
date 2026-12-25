extension Shrink {
    public struct ElementWise<Item, Input: MutableCollection<Item>, ShrinkSequence: Sequence<Item>>: Sequence {
        @usableFromInline let input: Input
        @usableFromInline let itemShrink: (Item) -> ShrinkSequence

        public init(_ input: Input, _ itemShrink: @escaping (Item) -> ShrinkSequence) {
            self.input = input
            self.itemShrink = itemShrink
        }
    }
}

extension Shrink.ElementWise {
    public typealias Element = Input

    public func makeIterator() -> Iterator {
        Iterator(old: input, current: input, itemShrink: itemShrink)
    }
}

extension Shrink {
    public static func shrinkArray<
        Item,
        Shrinker: Sequence<Item>,
        Input: RemovableCollection<Item> & MutableCollection<Item>
    >(
        _ array: Input,
        shrinker: @escaping (Item) -> Shrinker,
        lowerBound: Int = 0
    )
        -> Shrink.Appended<Shrink.Omit<Input>, Shrink.ElementWise<Item, Input, Shrinker>>
    {
        omitSingleElement(from: array, lowerBound: lowerBound).append(ElementWise(array, shrinker))
    }
}
