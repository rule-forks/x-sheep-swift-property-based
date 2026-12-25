public import Testing

public struct MaximumAttemptsTrait: TestTrait, SuiteTrait, TestScoping {

    var value: Int
}

extension Trait where Self == MaximumAttemptsTrait {
    public static func maximumAttempts(_ limit: Int) -> Self {
        precondition(limit >= 0, "Limit must have a positive value.")
        return Self(value: limit)
    }
}

extension MaximumAttemptsTrait {
    @_documentation(visibility: internal)
    public var isRecursive: Bool { false }

    @concurrent
    public func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable @concurrent () async throws -> Void
    ) async throws {
        try await Self.$_maxAttempts.withValue(value) {
            try await function()
        }
    }

    @TaskLocal static var _maxAttempts: Int?
}
