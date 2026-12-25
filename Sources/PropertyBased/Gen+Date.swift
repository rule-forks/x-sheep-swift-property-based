#if canImport(Foundation)
    public import Foundation

    let defaultYear = 2026
    let yearWindow = 60

    @usableFromInline let defaultYearRange = (defaultYear - yearWindow)...(defaultYear + yearWindow)
    let preferredDistanceFromNow: TimeInterval = 60 * 20
    let secondsPerDay: TimeInterval = 60 * 60 * 24

    extension Gen where Value == Int {
        @inlinable public static var year: Generator<Int, Shrink.Integer<Int>> {
            year(in: defaultYearRange)
        }

        public static func year(in range: some RangeExpression<Int>) -> Generator<Int, Shrink.Integer<Int>> {
            let actualRange = ClosedRange(years: range)
            let currentYear = Calendar.current.component(.year, from: Date())

            return .init(
                run: { rng in Int.random(in: actualRange, using: &rng) },
                shrink: { $0.shrink(within: actualRange, towards: currentYear) }
            )
        }
    }

    extension Gen where Value == Date {
        @_documentation(visibility: internal)
        public typealias DateTimeShrink = Shrink.Appended<Shrink.Floating<TimeInterval>, Shrink.TruncateTime>

        @inlinable public static var dateTime: Generator<Date, DateTimeShrink> {
            dateTime(inYear: defaultYearRange)
        }

        @inlinable public static func dateTime(inYear year: Int) -> Generator<Date, DateTimeShrink> {
            return dateTime(inYear: year...year)
        }

        public static func dateTime(inYear range: some RangeExpression<Int>) -> Generator<Date, DateTimeShrink> {
            let actualRange = ClosedRange(years: range)

            guard let lower = DateComponents(calendar: .neutral, year: actualRange.lowerBound, month: 1, day: 1).date,
                let upper = DateComponents(calendar: .neutral, year: actualRange.upperBound + 1, month: 1, day: 1).date
            else {
                preconditionFailure("dateTime(inYear:) got invalid year range: \(range)")
            }

            return dateTime(in: lower..<upper)
        }

        public static func dateTime(in range: PartialRangeFrom<Date>) -> Generator<Date, DateTimeShrink> {
            let upper = range.lowerBound.shifted(years: yearWindow)
            return dateTime(in: range.lowerBound..<upper)
        }

        public static func dateTime(in range: PartialRangeUpTo<Date>) -> Generator<Date, DateTimeShrink> {
            let lower = range.upperBound.shifted(years: -yearWindow)
            return dateTime(in: lower..<range.upperBound)
        }

        public static func dateTime(in range: Range<Date>) -> Generator<Date, DateTimeShrink> {
            precondition(!range.isEmpty, "Range must not be empty")

            let interval = range.lowerBound.timeIntervalSinceReferenceDate..<range.upperBound.timeIntervalSinceReferenceDate
            let end = Date().timeIntervalSinceReferenceDate

            return .init(
                run: { rng, _ in TimeInterval.random(in: interval, using: &rng) },
                shrink: {
                    let seq =
                        abs($0.distance(to: end)) > preferredDistanceFromNow
                        ? $0.shrink(within: interval, towards: end) : nil
                    return Shrink.Appended(first: seq, second: Shrink.TruncateTime($0, roundUp: end > $0))
                },
                finalResult: { Date(timeIntervalSinceReferenceDate: $0) }
            )
        }
    }

    extension Gen where Value == Date {
        @inlinable public static var date: Generator<Date, Shrink.Integer<Int>> {
            date(inYear: defaultYearRange)
        }

        @inlinable public static func date(inYear year: Int) -> Generator<Date, Shrink.Integer<Int>> {
            return date(inYear: year...year)
        }

        public static func date(inYear range: some RangeExpression<Int>) -> Generator<Date, Shrink.Integer<Int>> {
            let actualRange = ClosedRange(years: range)

            guard let lower = DateComponents(calendar: .neutral, year: actualRange.lowerBound, month: 1, day: 1).date,
                let upper = DateComponents(calendar: .neutral, year: actualRange.upperBound, month: 12, day: 31).date
            else {
                preconditionFailure("date(inYear:) got invalid year range: \(range)")
            }

            return date(in: lower...upper)
        }

        public static func date(in range: PartialRangeFrom<Date>) -> Generator<Date, Shrink.Integer<Int>> {
            let upper = range.lowerBound.shifted(years: yearWindow)
            return date(in: range.lowerBound...upper)
        }

        public static func date(in range: PartialRangeUpTo<Date>) -> Generator<Date, Shrink.Integer<Int>> {
            let newUpper = range.upperBound.timeIntervalSinceReferenceDate - secondsPerDay
            return date(in: ...Date(timeIntervalSinceReferenceDate: newUpper))
        }

        public static func date(in range: PartialRangeThrough<Date>) -> Generator<Date, Shrink.Integer<Int>> {
            let lower = range.upperBound.shifted(years: -yearWindow)
            return date(in: lower...range.upperBound)
        }

        public static func date(in range: Range<Date>) -> Generator<Date, Shrink.Integer<Int>> {
            precondition(!range.isEmpty, "Range must not be empty")

            let newUpper = range.upperBound.timeIntervalSinceReferenceDate - secondsPerDay
            return date(in: range.lowerBound...Date(timeIntervalSinceReferenceDate: newUpper))
        }

        public static func date(in range: ClosedRange<Date>) -> Generator<Date, Shrink.Integer<Int>> {
            let interval =
                Int(
                    range.lowerBound.timeIntervalSinceReferenceDate / secondsPerDay
                )...Int(
                    range.upperBound.timeIntervalSinceReferenceDate / secondsPerDay
                )
            let end = Int(Date().timeIntervalSinceReferenceDate / secondsPerDay)

            return .init(
                run: { rng, _ in Int.random(in: interval, using: &rng) },
                shrink: { $0.shrink(within: interval, towards: end) },
                finalResult: { Date(timeIntervalSinceReferenceDate: TimeInterval($0) * secondsPerDay) }
            )
        }
    }

    extension ClosedRange where Bound == Int {
        @usableFromInline init(years range: some RangeExpression<Bound>) {
            let fullRange = ClosedRange(range)

            switch (fullRange.lowerBound, fullRange.upperBound) {
            case (.min, .max):
                self = defaultYearRange

            case (.min, _):
                self = fullRange.upperBound - yearWindow...fullRange.upperBound

            case (_, .max):
                self = fullRange.lowerBound...fullRange.lowerBound + yearWindow

            default:
                self = fullRange
            }
        }
    }

#endif
