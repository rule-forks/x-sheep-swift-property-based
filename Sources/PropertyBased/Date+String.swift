#if canImport(Foundation)
    public import Foundation

    extension Calendar {
        static var neutral: Calendar {
            var cal = Calendar(identifier: .iso8601)
            cal.timeZone = .gmt
            return cal
        }
    }

    extension Date {
        func shifted(years: Int) -> Date {
            guard let date = Calendar.neutral.date(byAdding: .year, value: years, to: self) else {
                preconditionFailure("No date is \(years) years from \(self)")
            }
            return date
        }
    }

    let dateFormats = [
        "yyyy-MM-dd",
        "yyyy-MM-dd'T'HH:mm:ss",
        "yyyy-MM-dd'T'HH:mm:ssZZZZZ",
        "yyyy-MM-dd'T'HH:mm:ss.SSS",
        "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ",
    ]

    extension Date: @retroactive ExpressibleByStringLiteral {
        public init(stringLiteral value: String) {
            let formatter = DateFormatter()
            formatter.calendar = .neutral
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(secondsFromGMT: 0)

            for format in dateFormats {
                formatter.dateFormat = format
                if let date = formatter.date(from: value) {
                    self = date
                    return
                }
            }

            preconditionFailure("\(value) is not a valid ISO 8601 date")
        }
    }

#endif
