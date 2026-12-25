extension Shrink {
    public struct Integer<IntegerType: FixedWidthInteger>: Sequence, IteratorProtocol {

        @usableFromInline var current: IntegerType
        @usableFromInline let end: IntegerType

        @usableFromInline init(from: IntegerType, bound: IntegerType) {
            current = bound
            end = from
        }
    }
}

extension FixedWidthInteger {

    @inlinable
    public func shrink(towards bound: Self) -> Shrink.Integer<Self> {
        Shrink.Integer(from: self, bound: bound)
    }

    public func shrink(within range: ClosedRange<Self>, towards bound: Self = 0) -> Shrink.Integer<Self> {
        if range.lowerBound > bound {
            shrink(towards: range.lowerBound)
        } else if range.upperBound < bound {
            shrink(towards: range.upperBound)
        } else {
            shrink(towards: bound)
        }
    }

    @inlinable
    public func shrink(within range: some RangeExpression<Self>, towards bound: Self = 0) -> Shrink.Integer<Self> {
        shrink(within: ClosedRange(range), towards: bound)
    }
}

extension Shrink.Integer: Sendable where IntegerType: Sendable {}
extension Shrink.Integer: BitwiseCopyable where IntegerType: BitwiseCopyable {}

extension Shrink.Integer {
    public typealias Element = IntegerType

    public mutating func next() -> IntegerType? {
        guard current != end else {
            return nil
        }
        defer {
            let rises = current < end
            let distance = IntegerType.Magnitude(
                truncatingIfNeeded: rises ? end &- current : current &- end
            )
            let step = IntegerType(truncatingIfNeeded: distance / 2)
            current = rises ? end &- step : end &+ step
        }
        return current
    }
}
