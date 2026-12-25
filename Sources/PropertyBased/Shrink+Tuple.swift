import Arbitrary

extension Shrink {
    public struct Tuple<Element>: Sequence {
        let draw: Arbitrary<Element>.Draw
    }
}

extension Shrink.Tuple {
    public func makeIterator() -> Iterator {
        return Iterator(smaller: draw.smaller.makeIterator())
    }
}

extension Shrink {
    public static func shrinkTuple<each Iter: Sequence>(
        _ tuple: (repeat (each Iter).Element),
        shrinkers: repeat @escaping ((each Iter).Element) -> each Iter
    ) -> Tuple<(repeat (each Iter).Element)> {
        return Tuple(
            draw: Arbitrary<(repeat (each Iter).Element)>.Draw(
                repeat Arbitrary<(each Iter).Element>.Draw(each tuple, reducing: each shrinkers)
            )
        )
    }
}

@available(*, unavailable)
extension Shrink.Tuple: Sendable {}
