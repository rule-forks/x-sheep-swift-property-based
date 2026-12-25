extension Shrink {
    public struct Floating<FloatType: FloatingPoint>: Sequence, IteratorProtocol {

        @usableFromInline var current: FloatType
        @usableFromInline var leap: FloatType

        @usableFromInline let first: FloatType
        @usableFromInline let end: FloatType

        @usableFromInline init(from: FloatType, bound: FloatType) {
            first = bound
            current = bound
            end = from

            leap = from - bound
            if leap.isNaN {
                current = .nan
            } else if leap.isInfinite {
                leap = leap > 0 ? .greatestFiniteMagnitude : -.greatestFiniteMagnitude
            }
        }
    }
}

extension FloatingPoint {
    @inlinable
    public func shrink(towards bound: Self) -> Shrink.Floating<Self> {
        Shrink.Floating(from: self, bound: bound)
    }

    public func shrink(within range: ClosedRange<Self>, towards bound: Self = 0) -> Shrink.Floating<Self> {
        if range.lowerBound > bound {
            shrink(towards: range.lowerBound)
        } else if range.upperBound < bound {
            shrink(towards: range.upperBound)
        } else {
            shrink(towards: bound)
        }
    }

    @inlinable public func shrink(within range: Range<Self>, towards bound: Self = 0) -> Shrink.Floating<Self> {
        shrink(within: range.lowerBound...range.upperBound.nextDown, towards: bound)
    }

    @inlinable public func shrink(
        within range: PartialRangeThrough<Self>,
        towards bound: Self = 0
    )
        -> Shrink.Floating<Self>
    {
        shrink(towards: min(bound, range.upperBound))
    }

    @inlinable public func shrink(
        within range: PartialRangeUpTo<Self>,
        towards bound: Self = 0
    )
        -> Shrink.Floating<Self>
    {
        shrink(towards: min(bound, range.upperBound.nextDown))
    }

    @inlinable public func shrink(
        within range: PartialRangeFrom<Self>,
        towards bound: Self = 0
    )
        -> Shrink.Floating<Self>
    {
        shrink(towards: max(bound, range.lowerBound))
    }
}

extension Shrink.Floating: Sendable where FloatType: Sendable {}
extension Shrink.Floating: BitwiseCopyable where FloatType: BitwiseCopyable {}

extension Shrink.Floating {
    public typealias Element = FloatType

    public mutating func next() -> FloatType? {
        guard !current.isNaN else {
            return nil
        }

        let hasReachedEnd = leap < 0 ? current <= end : current >= end
        guard !hasReachedEnd, leap != 0 else {
            return nil
        }

        if current.isInfinite {
            defer { current = current > 0 ? .greatestFiniteMagnitude : -.greatestFiniteMagnitude }
            return current
        }

        defer {
            let newValue = current + leap
            current = newValue != current ? newValue : end
        }

        leap /= 2
        return current
    }
}
