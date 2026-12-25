public enum Gen<Value> {}

extension Gen where Value: Sendable {
    @inlinable
    public static func always(_ value: Value) -> Generator<Value, Shrink.None<Value>> {
        return Generator { _ in value }
    }
}

extension Gen where Value == Bool {
    public static var bool: Generator<Bool, Repeated<Bool>> { bool() }

    public static func bool(_ rate: Float = 0.5) -> Generator<Bool, Repeated<Bool>> {
        Generator(
            run: { rng in Float.random(in: 0..<1, using: &rng) < rate },
            shrink: { wasTrue in repeatElement(false, count: wasTrue ? 1 : 0) }
        )
    }
}
