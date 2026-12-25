import Arbitrary
public import Testing

public func propertyCheck<InputValue, ResultValue>(
    count: Int = 100,
    input: Generator<ResultValue, some Sequence<InputValue>>,
    perform body: @concurrent (ResultValue) async throws -> Void,
    isolation: isolated (any Actor)? = #isolation,
    sourceLocation: SourceLocation = #_sourceLocation
) async {

    precondition(Test.Case.current != nil, "This function must be called from within a Test.")
    precondition(count >= 0, "count must be a non-negative number")

    guard count > 0 else { return }

    let fixedRng = FixedSeedTrait.fixedRandom
    var rngWithIssues: (rng: Xoshiro, value: InputValue, isError: Bool)?

    let actualCount = fixedRng != nil ? 1 : count
    let runLimit = MaximumAttemptsTrait._maxAttempts

    for _ in 0..<actualCount {
        guard !Task.isCancelled else { return }

        var rng = fixedRng?.rng ?? Xoshiro()
        let rngCopy = rng

        let inputValue: InputValue
        let resultValue: ResultValue
        do throws(GeneratorError) {
            (inputValue, resultValue) = try input.runFull(&rng, runLimit ?? 10000)
        } catch {
            var failureMessage = error.description
            if runLimit == nil {
                failureMessage += "\n\nYou can add `.maximumAttempts()` to the Test or Suite to increase the limit."
            }

            if fixedRng == nil {
                let seed = rngCopy.traitHint
                failureMessage += "\n\nAdd `.fixedSeed\(seed)` to the Test to reproduce this issue."
            }

            Issue.record("\(failureMessage)", sourceLocation: sourceLocation)
            return
        }

        let foundIssues = await countIssues(isolation: isolation, suppress: EnableShrinkTrait.isEnabled, sourceLocation: sourceLocation) {
            try await body(resultValue)
        }

        if foundIssues.errors > 0 {
            rngWithIssues = (rngCopy, inputValue, isError: true)
            break
        } else if rngWithIssues == nil, foundIssues.warnings > 0 {
            rngWithIssues = (rngCopy, inputValue, isError: false)
        }
    }

    if let rngWithIssues {
        let seed = rngWithIssues.rng.traitHint

        var shrunkenInput = rngWithIssues.value
        var isErrorLevel = rngWithIssues.isError
        var shrinkCount = 0

        if EnableShrinkTrait.isEnabled {
            let failing = Arbitrary<(input: InputValue, result: ResultValue)>.Draw(
                (shrunkenInput, input._mapFilter(shrunkenInput)!),
                reducing: { failing in
                    input._shrinker(failing.input).lazy.compactMap { candidate in
                        input._mapFilter(candidate).map { (input: candidate, result: $0) }
                    }
                }
            )
            var search = Arbitrary.Search(failing, within: .max)
            while let candidate = search.candidate {
                guard !Task.isCancelled else { return }

                let shrunkIssues = await countIssues(isolation: isolation, suppress: true, sourceLocation: nil) {
                    try await body(candidate.result)
                }

                if shrunkIssues.errors > 0 || (shrunkIssues.warnings > 0 && !isErrorLevel) {
                    search.accept()
                    shrinkCount += 1
                } else {
                    search.reject()
                }
            }
            shrunkenInput = search.value.input
        }

        if EnableShrinkTrait.isEnabled {
            let finalCount = await countIssues(isolation: isolation, suppress: false, sourceLocation: sourceLocation) {
                try await body(input._mapFilter(shrunkenInput)!)
            }
            if finalCount.errors > 0 {
                isErrorLevel = true
            }
        }

        let resultValue = input._mapFilter(rngWithIssues.value)!
        let originalParamLabel = String(describingForTest: resultValue)

        let failureMessage: String

        let issueTypeLabel = isErrorLevel ? "Failure" : "Warning"

        if shrinkCount == 0 {
            failureMessage = "\(issueTypeLabel) occured with input \(originalParamLabel)."
        } else {
            let shrunkParamLabel = String(describingForTest: input._mapFilter(shrunkenInput)!)
            failureMessage =
                "\(issueTypeLabel) occured with input \(shrunkParamLabel).\n(shrunk down from \(originalParamLabel) after \(shrinkCount) iteration\(shrinkCount != 1 ? "s" : ""))"
        }

        if fixedRng == nil {
            if isErrorLevel {
                Issue.record(
                    "\(failureMessage)\n\nAdd `.fixedSeed\(seed)` to the Test to reproduce this issue.",
                    sourceLocation: sourceLocation
                )
            }

            if !isErrorLevel {
                Issue.record(
                    "\(failureMessage)\n\nAdd `.fixedSeed\(seed)` to the Test to reproduce this issue.",
                    severity: .warning,
                    sourceLocation: sourceLocation
                )
            }

        } else {
            Issue.record("\(failureMessage)", sourceLocation: sourceLocation)
        }
        return
    }
}
