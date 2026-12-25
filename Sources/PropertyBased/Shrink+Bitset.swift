extension Shrink {
    public struct Bitwise<Element: FixedWidthInteger>: Sequence {
        @usableFromInline let initial: Element

        @inlinable public init(_ initial: Element) {
            self.initial = initial
        }
    }
}

extension Shrink.Bitwise {
    public func makeIterator() -> Iterator {
        Iterator(value: Element.Magnitude(truncatingIfNeeded: initial))
    }
}

extension Shrink.Bitwise: Sendable where Element: Sendable {}
extension Shrink.Bitwise: BitwiseCopyable where Element: BitwiseCopyable {}
