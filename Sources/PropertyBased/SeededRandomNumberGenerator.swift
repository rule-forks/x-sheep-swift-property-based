public protocol SeededRandomNumberGenerator: RandomNumberGenerator, Hashable, Sendable {

    associatedtype Seed: Sendable

    var currentSeed: Seed { get }

    init?(seed: Seed)

    init()
}
