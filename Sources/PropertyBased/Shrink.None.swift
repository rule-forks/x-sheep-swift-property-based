extension Shrink {
    @frozen public struct None<Element>: Sequence, IteratorProtocol, Sendable {
        @inlinable public init() {}
    }
}

extension Shrink.None {
    @inlinable public func next() -> Element? { nil }
}
