import Foundation
import PropertyBased
import Synchronization
import Testing

struct Property: Sendable {
    let kind: Int
    let bound: Int
    let answer: Int
    let shrinks: Bool

    init(_ random: inout Random) {
        kind = random.number(0...3)
        bound = random.pick([1, 2, 3, 5, 8, 13, 30])
        answer = random.number(0...4)
        shrinks = random.chance(85)
    }

    var text: String {
        "fails " + ["over \(bound) bytes", "with the digit \(bound % 10)", "when its bytes add up to a multiple of \(bound)", "over \(bound) digits"][kind]
            + ", by " + ["an expectation", "an expectation", "an error", "a warning", "two expectations"][answer] + (shrinks ? "" : ", not shrunk")
    }

    func fails(_ value: String) -> Bool {
        switch kind {
        case 0: value.utf8.count > bound
        case 1: value.contains("\(bound % 10)")
        case 2: value.utf8.reduce(0) { $0 + Int($1) } % bound == 0
        default: value.utf8.count { (48...57).contains($0) } > bound
        }
    }
}

struct Broken: Error {}

private final class Record: Sendable {
    let lines = Mutex<[String]>([])
    func add(_ line: String) { lines.withLock { $0.append(line) } }
    var all: [String] { lines.withLock { $0 } }
}

extension Trial {
    func check() throws -> String {
        guard let test = Test.current else { throw Unreadable() }
        let testCase = Test.Case.current
        let (recorded, tried) = (Record(), Record())
        let done = DispatchSemaphore(value: 0)
        let (property, recipe, seed) = (property, recipe, seed)
        Task {
            let capture = IssueHandlingTrait.compactMapIssues { issue in
                recorded.add("\(issue.severity) \(issue.comments.map(\.rawValue)) \(issue.error.map { "\($0)" } ?? "")")
                return nil
            }
            let seeded = FixedSeedTrait.fixedSeed(seed.0, seed.1, seed.2, seed.3)
            let shrinking = EnableShrinkTrait.shrinking(property.shrinks)
            try? await capture.provideScope(for: test, testCase: testCase) {
                try await shrinking.provideScope(for: test, testCase: testCase) {
                    try await MaximumAttemptsTrait.maximumAttempts(200).provideScope(for: test, testCase: testCase) {
                        await seeded.provideScope(for: test, testCase: testCase) {
                            await propertyCheck(input: recipe.generator) { value in
                                tried.add(value)
                                guard property.fails(value) else { return }
                                switch property.answer {
                                case 2: throw Broken()
                                case 3: Issue.record("warned", severity: .warning)
                                case 4:
                                    Issue.record("first")
                                    Issue.record("second")
                                default: Issue.record("failed")
                                }
                            }
                        }
                    }
                }
            }
            done.signal()
        }
        done.wait()
        return (recorded.all + ["tried"] + tried.all).joined(separator: "\n")
    }
}
