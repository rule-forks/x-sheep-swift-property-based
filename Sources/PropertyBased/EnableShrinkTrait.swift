public import Testing

public struct EnableShrinkTrait: TestTrait, SuiteTrait, TestScoping {
    var shouldEnable: Bool
}

extension Trait where Self == EnableShrinkTrait {
    public static var shrinking: Self { shrinking(true) }

    public static func shrinking(_ enabled: Bool = true) -> Self {
        return Self(shouldEnable: enabled)
    }
}

extension EnableShrinkTrait {
    #if EnableShrinking
        @TaskLocal static var isEnabled = true
    #else
        @TaskLocal static var isEnabled = false
    #endif

    @_documentation(visibility: internal)
    public var isRecursive: Bool { false }

    @concurrent
    public func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable @concurrent () async throws -> Void
    ) async throws {
        try await Self.$isEnabled.withValue(shouldEnable) {
            try await function()
        }
    }
}
