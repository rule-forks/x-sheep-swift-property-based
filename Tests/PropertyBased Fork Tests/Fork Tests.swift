import PropertyBased
import Testing

@Suite struct `Fork Tests` {
    @Test func `a seed written for the original gives the original's values`() throws {
        var generator = try #require(Xoshiro(seed: "I9kE/glCt1MIxbFsddPUSiKFAAJBGKPHSre93c+Wz9E="))
        let values = zip(Gen.int(in: 0...1000), Gen.letter.string(of: 3...5), Gen.double(in: 0...1)).run(using: &generator)
        #expect("\(values)" == #"(706, "RajOe", 0.32371247303770334)"#)
    }

    @Test func `a seed's text ends in the one padding sign of RFC 4648`() {
        let text = "I9kE/glCt1MIxbFsddPUSiKFAAJBGKPHSre93c+Wz9E"
        #expect(Xoshiro(seed: text + "=")?.currentSeed == text + "=")
        #expect(Xoshiro(seed: text) == nil)
        #expect(Xoshiro(seed: text + "==") == nil)
        #expect(Xoshiro(seed: text.dropLast() + "=E") == nil)
        #expect(Xoshiro(seed: text + "=\n") == nil)
    }

    @Test func `an integer shrinks by halves from the bound to its neighbour`() {
        #expect(Array(100.shrink(towards: 0)) == [0, 50, 75, 88, 94, 97, 99])
        #expect(Array((-100).shrink(towards: 0)) == [0, -50, -75, -88, -94, -97, -99])
        #expect(Array(Int8.max.shrink(towards: .min)).first == .min)
        #expect(Array(Int8.min.shrink(towards: .max)).last == -127)
        #expect(Array(7.shrink(towards: 7)).isEmpty)
    }

    @Test func `an erased generator of optional values keeps both kinds`() {
        var generator = Xoshiro(seed: (1, 2, 3, 4))
        let erased = Gen.int(in: 0...9).optional(valueRate: 0.5).eraseToAny()
        let values = (0..<40).map { _ in erased.run(using: &generator) }
        #expect(values.contains(nil))
        #expect(values.contains { $0 != nil })
    }

    @Test func `one of several generators draws from each`() {
        var generator = Xoshiro(seed: (1, 2, 3, 4))
        let either = Gen.oneOf(Gen.int(in: 0...9).map { "\($0)" }, Gen.always("none"))
        let values = Set((0..<60).map { _ in either.run(using: &generator) })
        #expect(values.contains("none"))
        #expect(values.count > 2)
    }
}
