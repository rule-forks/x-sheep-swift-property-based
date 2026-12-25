// Adapted from https://github.com/pointfreeco/swift-gen
// Copyright (c) 2019 Point-Free, Inc. MIT License

@_documentation(visibility: internal)
public typealias SendableHashableType = Hashable & SendableMetatype

extension Gen {
    @inlinable
    public static func element<C>(of collection: C) -> Generator<Value, Shrink.None<Value>>
    where C: Collection & Sendable, Value == C.Element? {
        return Generator { rng in collection.randomElement(using: &rng) }
    }

    @inlinable
    public static func shuffled<C>(_ collection: C) -> Generator<Value, Shrink.None<Value>>
    where C: Collection & Sendable, Value == [C.Element] {
        return Generator { rng in collection.shuffled(using: &rng) }
    }
}

extension Generator where InputValue: Sendable, ResultValue: Collection & Sendable {
    @inlinable
    public var element: Generator<ResultValue.Element?, Shrink.None<ResultValue.Element?>> {
        return .init(run: { rng in
            let value = self.run(using: &rng)
            return value.randomElement(using: &rng)
        })
    }
}

extension Gen where Value: CaseIterable & Sendable, Value.AllCases: Sendable {
    @inlinable
    public static var `case`: Generator<Value, Shrink.None<Value>> {
        precondition(!Value.allCases.isEmpty, "CaseIterable must have at least one case")
        return .init { rng in
            guard let element = Value.allCases.randomElement(using: &rng) else {
                preconditionFailure("CaseIterable must have at least one case")
            }
            return element
        }
    }
}

extension Generator {
    @_documentation(visibility: internal)
    public typealias ArrayShrink = Shrink.Appended<
        Shrink.Omit<[InputValue]>, Shrink.ElementWise<InputValue, [InputValue], ShrinkSequence>
    >

    @inlinable
    public func array(of count: ClosedRange<Int>) -> Generator<[ResultValue], ArrayShrink> {
        return .init(
            run: { rng, limit throws(GeneratorError) in
                let itemCount = Int.random(in: count, using: &rng)

                var collection: [InputValue] = []

                collection.reserveCapacity(itemCount)
                for _ in 0..<itemCount {
                    collection.append(try self.runFull(&rng, limit).input)
                }
                return collection
            },
            shrink: {
                Shrink.shrinkArray($0, shrinker: _shrinker, lowerBound: count.lowerBound)
            },
            finalResult: {
                return $0.compactMap(self._mapFilter)
            }
        )
    }

    @inlinable
    public func array(of count: Int) -> Generator<[ResultValue], ArrayShrink> {
        return array(of: count...count)
    }

    @inlinable
    public func dictionary<K: SendableHashableType, V>(
        ofAtMost count: ClosedRange<Int>
    ) -> Generator<
        [K: V], ArrayShrink
    >
    where ResultValue == (K, V) {
        return array(of: count).map {
            Dictionary($0, uniquingKeysWith: { a, _ in a })
        }
    }

    @inlinable
    public func dictionary<K: SendableHashableType, V>(ofAtMost count: Int) -> Generator<[K: V], ArrayShrink>
    where ResultValue == (K, V) {
        return dictionary(ofAtMost: count...count)
    }
}

extension Generator where ResultValue: SendableHashableType {
    @inlinable
    public func set(ofAtMost count: ClosedRange<Int>) -> Generator<Set<ResultValue>, ArrayShrink> {
        return array(of: count).map { Set($0) }
    }

    @inlinable
    public func set(ofAtMost count: Int) -> Generator<Set<ResultValue>, ArrayShrink> {
        return set(ofAtMost: count...count)
    }
}

extension Gen where Value: OptionSet & Sendable, Value.RawValue: FixedWidthInteger & Sendable {
    public static var optionSet: Generator<Value, Shrink.Bitwise<Value.RawValue>> {
        Gen<Value.RawValue>.bitSet.map { Value(rawValue: $0) }
    }

    public static func optionSet(of options: Value) -> Generator<Value, Shrink.Bitwise<Value.RawValue>> {
        Gen<Value.RawValue>.bitSet(mask: options.mask).map { Value(rawValue: $0) }
    }
}

extension OptionSet {
    var mask: RawValue { rawValue }
}
