#if canImport(Foundation)
    public import Foundation
#endif

public enum GeneratorError: Equatable, Error, CustomStringConvertible {
    case runLimitExceeded(Int)
}

#if canImport(Foundation)
    extension GeneratorError: LocalizedError {
        public var localizedDescription: String { description }
    }
#endif

extension GeneratorError {

    public var description: String {
        switch self {
        case .runLimitExceeded(let count):
            "Failed to generate a valid input after \(count) attempts. Check if the Generator is filtering too many values."
        }
    }
}
