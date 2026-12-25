@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
@usableFromInline let attosecondsPerSecond: Int128 = 1_000_000_000_000_000_000

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension Duration {
    @usableFromInline var int128: Int128 {
        Int128(self.components.attoseconds) + (Int128(self.components.seconds) * attosecondsPerSecond)
    }

    @usableFromInline init(_ int128: Int128) {
        self.init(
            secondsComponent: Int64(int128 / attosecondsPerSecond),
            attosecondsComponent: Int64(int128 % attosecondsPerSecond)
        )
    }
}

@available(macOS 15.0, iOS 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
extension Gen where Value == Duration {
    @inlinable public static func duration(
        in range: ClosedRange<Duration>
    ) -> Generator<
        Duration, Shrink.Integer<Int128>
    > {
        let seconds = range.lowerBound.int128...range.upperBound.int128

        return Gen<Int128>.value(in: seconds).map { Duration($0) }
    }
}
