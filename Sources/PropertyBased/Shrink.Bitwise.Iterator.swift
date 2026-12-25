extension Shrink.Bitwise {

    public struct Iterator: IteratorProtocol {
        @usableFromInline var value: Element.Magnitude

        @usableFromInline var index: Int = 0
    }
}

extension Shrink.Bitwise.Iterator {
    public mutating func next() -> Element? {
        while index < Element.bitWidth {
            let result = value & ~(1 << index)
            index += 1
            if result != value {
                return Element(truncatingIfNeeded: result)
            }
        }

        return nil
    }
}
extension Shrink.Bitwise.Iterator: Sendable where Element.Magnitude: Sendable {}
extension Shrink.Bitwise.Iterator: BitwiseCopyable where Element.Magnitude: BitwiseCopyable {}
