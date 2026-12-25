// Adapted from https://github.com/pointfreeco/swift-gen
// Copyright (c) 2019 Point-Free, Inc. MIT License

extension Gen where Value: BinaryFloatingPoint & Sendable, Value.RawSignificand: FixedWidthInteger {
    @inlinable
    public static func value(in range: ClosedRange<Value>) -> Generator<Value, Shrink.Floating<Value>> {
        return .init(
            run: { rng in Value.random(in: range, using: &rng) },
            shrink: { $0.shrink(within: range) }
        )
    }

    @inlinable
    public static func value(in range: Range<Value>) -> Generator<Value, Shrink.Floating<Value>> {
        return .init(
            run: { rng in Value.random(in: range, using: &rng) },
            shrink: { $0.shrink(within: range) }
        )
    }
}

extension Gen where Value == Float {
    @inlinable
    public static func float(in range: ClosedRange<Float>) -> Generator<Float, Shrink.Floating<Float>> {
        return value(in: range)
    }

    @inlinable
    public static func float(in range: Range<Float>) -> Generator<Float, Shrink.Floating<Float>> {
        return value(in: range)
    }
}

extension Gen where Value == Double {
    @inlinable
    public static func double(in range: ClosedRange<Double>) -> Generator<Double, Shrink.Floating<Double>> {
        return value(in: range)
    }

    @inlinable
    public static func double(in range: Range<Double>) -> Generator<Double, Shrink.Floating<Double>> {
        return value(in: range)
    }
}

#if !((os(macOS) || targetEnvironment(macCatalyst)) && arch(x86_64))
    @available(macOS 11.0, iOS 14.0, watchOS 7.0, tvOS 14.0, *)
    extension Gen where Value == Float16 {
        @inlinable
        public static func float16(in range: ClosedRange<Float16>) -> Generator<Float16, Shrink.Floating<Float16>> {
            return value(in: range)
        }

        @inlinable
        public static func float16(in range: Range<Float16>) -> Generator<Float16, Shrink.Floating<Float16>> {
            return value(in: range)
        }
    }
#endif

#if !(os(Windows) || os(Android)) && (arch(i386) || arch(x86_64))
    extension Gen where Value == Float80 {
        @inlinable
        public static func float80(in range: ClosedRange<Float80>) -> Generator<Float80, Shrink.Floating<Float80>> {
            return value(in: range)
        }

        @inlinable
        public static func float80(in range: Range<Float80>) -> Generator<Float80, Shrink.Floating<Float80>> {
            return value(in: range)
        }
    }
#endif

#if canImport(Foundation)
    public import Foundation
    extension Gen where Value == CGFloat {
        @inlinable
        public static func cgFloat(in range: ClosedRange<CGFloat>) -> Generator<CGFloat, Shrink.Floating<CGFloat>> {
            return value(in: range)
        }

        @inlinable
        public static func cgFloat(in range: Range<CGFloat>) -> Generator<CGFloat, Shrink.Floating<CGFloat>> {
            return value(in: range)
        }
    }
#endif
