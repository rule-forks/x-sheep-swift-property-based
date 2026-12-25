public import Testing

public struct FixedSeedTrait: TestTrait, TestScoping {
    init(_ rng: Xoshiro?, _ sourceLocation: SourceLocation) {
        self.rng = rng
        self.sourceLocation = sourceLocation
    }

    let rng: Xoshiro?
    let sourceLocation: SourceLocation
}

extension Trait where Self == FixedSeedTrait {
    public static func fixedSeed(_ seed: StaticString, sourceLocation: SourceLocation = #_sourceLocation) -> Self {
        let rng = Xoshiro(seed: seed.description)
        return Self(rng, sourceLocation)
    }

    public static func fixedSeed(
        _ s1: UInt64,
        _ s2: UInt64,
        _ s3: UInt64,
        _ s4: UInt64,
        sourceLocation: SourceLocation = #_sourceLocation
    ) -> Self {
        let rng = Xoshiro(seed: (s1, s2, s3, s4))
        return Self(rng, sourceLocation)
    }
}

extension FixedSeedTrait {

    @TaskLocal
    static var fixedRandom: (rng: Xoshiro, location: SourceLocation)?

    @concurrent
    public func provideScope(for test: Test, testCase: Test.Case?, performing function: @concurrent () async throws -> Void) async {
        if let existing = Self.fixedRandom {
            Issue.record("Two different fixed seeds are used in the same test.", sourceLocation: existing.location)
            return
        }

        guard let rng else {
            Issue.record(
                "An invalid seed was provided. Remove the fixedSeed Trait from the Test.",
                sourceLocation: sourceLocation
            )
            return
        }

        let foundIssues = await countIssues(suppress: false, sourceLocation: sourceLocation) {
            try await Self.$fixedRandom.withValue((rng, location: sourceLocation)) {
                try await function()
            }
        }

        if foundIssues.errors == 0 {
            Issue.record(
                "A fixed seed was used, but no expectation failure occured. The property was not tested fully.",
                sourceLocation: sourceLocation
            )
        }
    }
}
