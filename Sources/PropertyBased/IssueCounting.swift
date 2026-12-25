import Synchronization
import Testing

struct CountResult {
    var errors: Int = 0
    var warnings: Int = 0
}

func countIssues(
    isolation: isolated (any Actor)? = #isolation,
    suppress: Bool,
    sourceLocation: SourceLocation? = nil,
    perform: @concurrent () async throws -> Void
) async
    -> CountResult
{
    // SAFETY: an issue is recorded from whichever task runs the expectation, so no actor can own the count; a Mutex does.
    let found = Mutex(CountResult())

    // SAFETY: the closure runs once, inside this call and in the caller's isolation, and is not stored.
    nonisolated(unsafe) let closure = perform

    let handler = IssueHandlingTrait.compactMapIssues { input in
        var issue = input
        if FixedSeedTrait.fixedRandom != nil {
            issue.isWarning = false
        }

        found.withLock {
            if issue.isWarning {
                $0.warnings += 1
            } else {
                $0.errors += 1
            }
        }
        guard !suppress else { return nil }
        return issue
    }

    do {
        try await handler.provideScope(for: Test.current!, testCase: Test.Case.current) {
            try await unsafe run(closure, in: isolation)
        }
    } catch {
        found.withLock { $0.errors += 1 }
        if !suppress, let sourceLocation {
            Issue.record(error, sourceLocation: sourceLocation)
        }
    }

    return found.withLock { $0 }
}

extension Issue {
    var isWarning: Bool {
        get { severity == .warning }
        set {
            severity = newValue ? .warning : .error
        }
    }
}

@inlinable
func run(_ closure: @concurrent () async throws -> Void, in isolation: isolated (any Actor)?) async throws {
    try await closure()
}
