// Adapted from https://github.com/pointfreeco/swift-gen
// Copyright (c) 2019 Point-Free, Inc. MIT License

@_documentation(visibility: internal)
public typealias SendableSequenceType = Sequence & SendableMetatype

public struct Generator<ResultValue, ShrinkSequence: SendableSequenceType>: Sendable {

    @usableFromInline
    internal var _runIntermediate: @Sendable (inout any SeededRandomNumberGenerator, Int) throws(GeneratorError) -> sending InputValue

    @usableFromInline
    internal var _mapFilter: @Sendable (InputValue) -> ResultValue?

    @usableFromInline
    internal var _shrinker: @Sendable (InputValue) -> ShrinkSequence
}

extension Generator {
    public func run<G: SeededRandomNumberGenerator>(using rng: inout G) -> sending ResultValue {
        do throws(GeneratorError) {
            return try runFull(&rng, Int.max).result
        } catch {
            preconditionFailure(error.description)
        }
    }

    public func run<G: SeededRandomNumberGenerator>(
        using rng: inout G,
        limit: Int
    )
        throws(GeneratorError) -> sending ResultValue
    {
        try runFull(&rng, limit).result
    }

    @_disfavoredOverload
    public func withoutShrink() -> Generator<ResultValue, Shrink.None<InputValue>> {
        .init(
            run: _runIntermediate,
            shrink: { _ in .init() },
            finalResult: self._mapFilter
        )
    }

    @inlinable
    @_documentation(visibility: private)
    @available(*, deprecated, message: "This generator already has no shrinker.")
    public func withoutShrink<T>() -> Generator<ResultValue, Shrink.None<T>> where ShrinkSequence == Shrink.None<T> {
        self
    }
}

extension Generator where InputValue == ResultValue {
    @inlinable
    public init(
        run: @Sendable @escaping (inout any SeededRandomNumberGenerator) -> sending ResultValue,
        shrink: @Sendable @escaping (InputValue) -> sending ShrinkSequence,
    ) {
        _runIntermediate = { rng, _ in run(&rng) }
        self._shrinker = shrink
        self._mapFilter = { $0 }
    }
}

extension Generator {
    @inlinable
    internal init(
        run: @Sendable @escaping (inout any SeededRandomNumberGenerator, Int) throws(GeneratorError) -> sending InputValue,
        shrink: @Sendable @escaping (InputValue) -> ShrinkSequence,
        finalResult: @Sendable @escaping (InputValue) -> ResultValue?
    ) {
        self._runIntermediate = run
        self._shrinker = shrink
        self._mapFilter = finalResult
    }
}

extension Generator where ShrinkSequence == Shrink.None<ResultValue> {
    @inlinable
    public init(
        run: @Sendable @escaping (inout any SeededRandomNumberGenerator) -> sending ResultValue
    ) {
        _runIntermediate = { rng, _ in run(&rng) }
        _shrinker = { _ in .init() }
        _mapFilter = { $0 }
    }
}

extension Generator {
    @inlinable
    public func map<NewValue>(
        _ transform: @Sendable @escaping (ResultValue) -> NewValue
    ) -> Generator<
        NewValue, ShrinkSequence
    > {
        return .init(
            run: _runIntermediate,
            shrink: _shrinker,
            finalResult: {
                if let result = self._mapFilter($0) {
                    return transform(result)
                }
                return nil
            }
        )
    }

    @inlinable
    public func map<NewValue, ItemA, ItemB>(
        _ transform: @Sendable @escaping (ItemA, ItemB) -> NewValue
    ) -> Generator<
        NewValue, ShrinkSequence
    > where ResultValue == (ItemA, ItemB) {
        return .init(
            run: _runIntermediate,
            shrink: _shrinker,
            finalResult: {
                if let result = self._mapFilter($0) {
                    return transform(result.0, result.1)
                }
                return nil
            }
        )
    }

    @inlinable
    public func compactMap<NewValue>(
        _ transform: @Sendable @escaping (ResultValue) -> NewValue?
    ) -> Generator<
        NewValue, ShrinkSequence
    > {
        return .init(
            run: _runIntermediate,
            shrink: _shrinker,
            finalResult: {
                if let result = self._mapFilter($0) {
                    return transform(result)
                }
                return nil
            }
        )
    }

    @inlinable
    public func filter(_ predicate: @Sendable @escaping (ResultValue) -> Bool) -> Generator<ResultValue, ShrinkSequence> {
        return self.compactMap { predicate($0) ? $0 : nil }
    }
}

extension Generator {
    @inlinable
    public var optional: Generator<ResultValue?, Shrink.WithNil<ShrinkSequence>> { optional() }

    public func optional(valueRate: Float = 0.75) -> Generator<ResultValue?, Shrink.WithNil<ShrinkSequence>> {
        return .init(
            run: { rng, limit throws(GeneratorError) in
                if Float.random(in: 0..<1, using: &rng) >= valueRate {
                    return nil as InputValue?
                }
                return try self._runIntermediate(&rng, limit)
            },
            shrink: { value in
                if let value {
                    Shrink.WithNil(_shrinker(value))
                } else {
                    Shrink.WithNil(nil)
                }
            },
            finalResult: { value in
                guard let value else {
                    return .some(.none)
                }

                let filtered = self._mapFilter(value)
                return filtered.flatMap { .some($0) }
            }
        )
    }

    @inlinable
    public func asResult<
        InFailure,
        FailSeq: Sequence<InFailure>,
        FailResult: Error,
    >(
        withFailure gen: Generator<FailResult, FailSeq>,
        successRate: Float = 0.75
    ) -> Generator<
        Result<ResultValue, FailResult>, Shrink.Tuple<(InputValue, InFailure, Bool)>
    > where InputValue: Sendable {
        zip(self, gen, Gen.bool(successRate).withoutShrink())
            .map { success, failure, isSuccess in
                isSuccess ? .success(success) : .failure(failure)
            }
    }
}

extension Generator {
    @inlinable public func eraseToAnySequence() -> Generator<ResultValue, AnySequence<InputValue>> {
        return .init(
            run: _runIntermediate,
            shrink: { AnySequence(_shrinker($0)) },
            finalResult: _mapFilter
        )
    }

    @inlinable public func eraseToAny() -> Generator<ResultValue, AnySequence<Any>> {
        return .init(
            run: { rng, limit throws(GeneratorError) in
                try self._runIntermediate(&rng, limit) as Any
            },
            shrink: {
                AnySequence(_shrinker(restored($0)).lazy.map { $0 as Any })
            },
            finalResult: {
                self._mapFilter(restored($0))
            }
        )
    }
}

extension Generator {
    public typealias InputValue = ShrinkSequence.Element

    @usableFromInline
    internal func runFull<G: SeededRandomNumberGenerator>(
        _ rng: inout G,
        _ limit: Int
    )
        throws(GeneratorError)
        -> sending (
            input: InputValue, result: ResultValue
        )
    {
        var arng: any SeededRandomNumberGenerator = rng
        defer { if let advanced = arng as? G { rng = advanced } }

        var attempts = 0

        while attempts <= limit {
            let run = try _runIntermediate(&arng, limit)

            if let ret = _mapFilter(run) {
                return (run, ret)
            }
            attempts += 1
        }
        throw .runLimitExceeded(limit)
    }
}

@usableFromInline
func restored<Value>(_ erased: Any) -> Value {
    guard let value = erased as? Value else {
        preconditionFailure("A value of type \(type(of: erased)) was not made by this generator")
    }
    return value
}
