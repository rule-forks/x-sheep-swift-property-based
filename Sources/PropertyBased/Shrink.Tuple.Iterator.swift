import Arbitrary

extension Shrink.Tuple {

    public final class Iterator: IteratorProtocol {
        let smaller: AnySequence<Arbitrary<Element>.Draw>.Iterator

        init(smaller: AnySequence<Arbitrary<Element>.Draw>.Iterator) {
            self.smaller = smaller
        }
    }
}

extension Shrink.Tuple.Iterator {
    public func next() -> Element? {
        return smaller.next()?.value
    }
}
@available(*, unavailable)
extension Shrink.Tuple.Iterator: Sendable {}
