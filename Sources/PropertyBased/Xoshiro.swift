// Adapted from https://github.com/pointfreeco/swift-gen
// Copyright (c) 2019 Point-Free, Inc. MIT License
// next() is adapted from https://github.com/mattgallagher/CwlUtils
// Copyright (c) 2017 Matt Gallagher. ISC License

import Binary
import IETF_RFC_4648

public struct Xoshiro: RandomNumberGenerator, BitwiseCopyable, Sendable {
    @usableFromInline var state: (UInt64, UInt64, UInt64, UInt64)

    @inlinable
    public init() {
        var rng = SystemRandomNumberGenerator()
        self.state = (rng.next(), rng.next(), rng.next(), rng.next())
    }

    @inlinable
    public init(seed: (UInt64, UInt64, UInt64, UInt64)) {
        self.state = seed
    }
}

extension Xoshiro: Hashable {
    public static func == (lhs: Xoshiro, rhs: Xoshiro) -> Bool {
        lhs.currentState == rhs.currentState
    }

    public func hash(into hasher: inout Hasher) {
        currentState.0.hash(into: &hasher)
        currentState.1.hash(into: &hasher)
        currentState.2.hash(into: &hasher)
        currentState.3.hash(into: &hasher)
    }
}

extension Xoshiro: SeededRandomNumberGenerator {
    public typealias Seed = String

    public init?(seed: String) {
        guard
            let bytes = IETF.RFC.`4648`.Base64.decode(
                seed,
                strictness: .init(rejectWhitespace: true, rejectNonzeroTrailingBits: false)
            ),
            bytes.count == 32,
            let first = UInt64(bytes: bytes[0..<8]),
            let second = UInt64(bytes: bytes[8..<16]),
            let third = UInt64(bytes: bytes[16..<24]),
            let fourth = UInt64(bytes: bytes[24..<32])
        else { return nil }

        self.init(seed: (first, second, third, fourth))
    }

    public var currentSeed: String {
        var bytes: [Byte] = []
        bytes.reserveCapacity(32)
        state.0.bytes(into: &bytes)
        state.1.bytes(into: &bytes)
        state.2.bytes(into: &bytes)
        state.3.bytes(into: &bytes)
        return bytes.span.base64.encoded()
    }

    var traitHint: String {
        "(\"\(currentSeed)\")"
    }
}

extension Xoshiro {

    public var currentState: (UInt64, UInt64, UInt64, UInt64) { state }

    @inlinable
    public mutating func next() -> UInt64 {
        let x = self.state.1 &* 5
        let result = ((x &<< 7) | (x &>> 57)) &* 9
        let t = self.state.1 &<< 17
        self.state.2 ^= self.state.0
        self.state.3 ^= self.state.1
        self.state.1 ^= self.state.2
        self.state.0 ^= self.state.3
        self.state.2 ^= t
        self.state.3 = (self.state.3 &<< 45) | (self.state.3 &>> 19)
        return result
    }
}
