import Foundation
import PropertyBased

struct Recipe: Sendable {
    typealias Made = Generator<String, AnySequence<Any>>

    let text: String
    let generator: Made

    init(_ text: String, _ generator: Made) {
        self.text = text
        self.generator = generator
    }

    init(_ random: inout Random, depth: Int) {
        self = depth == 0 ? Self.plain(&random) : Self.combined(&random, depth: depth)
    }
}

private func written<Value, Smaller>(_ generator: Generator<Value, Smaller>) -> Recipe.Made {
    generator.map { "\($0)" }.eraseToAny()
}

enum Direction: CaseIterable, Sendable { case north, south, east, west }

struct Flags: OptionSet, Sendable {
    let rawValue: UInt16
}

struct Halves: Sequence, IteratorProtocol, Sendable {
    var value: Int
    mutating func next() -> Int? {
        guard value != 0 else { return nil }
        value /= 2
        return value
    }
}

extension Recipe {
    private static func range(_ random: inout Random) -> ClosedRange<Int> {
        let (first, second) = (random.number(-300...300), random.number(-300...300))
        return min(first, second)...max(first, second)
    }

    private static func count(_ random: inout Random) -> ClosedRange<Int> {
        let least = random.number(0...3)
        return least...(least + random.number(0...5))
    }

    private static func plain(_ random: inout Random) -> Recipe {
        let range = range(&random)
        let (low, high) = (Double(range.lowerBound), Double(range.upperBound))
        let count = count(&random)
        let rate = Float(random.number(0...10)) / 10
        let small = UInt8(range.upperBound.magnitude % 256)
        let year = 1900 + range.count % 50
        switch random.number(0...33) {
        case 0: return Recipe("int \(range)", written(Gen.int(in: range)))
        case 1: return Recipe("int from \(range.lowerBound)", written(Gen.int(in: range.lowerBound...)))
        case 2: return Recipe("int below \(range.upperBound)", written(Gen.int(in: ..<range.upperBound)))
        case 3: return Recipe("int", written(Gen.int()))
        case 4: return Recipe("int8", written(Gen.int8()))
        case 5: return Recipe("uint8 to \(small)", written(Gen.uint8(in: ...small)))
        case 6: return Recipe("uint64", written(Gen.uint64()))
        case 7: return Recipe("int128", written(Gen.int128()))
        case 8: return Recipe("int32 and uint16", written(zip(Gen.int32(), Gen.uint16())))
        case 9: return Recipe("double \(range)", written(Gen.double(in: low...high)))
        case 10: return Recipe("double up to \(high + 1)", written(Gen.double(in: low..<(high + 1))))
        case 11: return Recipe("float \(range)", written(Gen.float(in: Float(low)...Float(high))))
        case 12: return Recipe("bool \(rate)", written(Gen.bool(rate)))
        case 13: return Recipe("always", written(Gen.always(range.lowerBound)))
        case 14: return Recipe("letters \(count)", written(Gen.letter.string(of: count)))
        case 15: return Recipe("letters or numbers \(count)", written(Gen.letterOrNumber.string(of: count)))
        case 16: return Recipe("ascii \(count)", written(Gen.ascii.string(of: count).map(\.debugDescription)))
        case 17: return Recipe("latin1 \(count)", written(Gen.latin1.string(of: count).map(\.debugDescription)))
        case 18: return Recipe("digits \(count)", written(Gen.number.string(of: count)))
        case 19: return Recipe("character", written(Gen.character(in: "a"..."é")))
        case 20: return Recipe("element", written(Gen<Int?>.element(of: Array(range.prefix(9)))))
        case 21: return Recipe("shuffled", written(Gen<[Int]>.shuffled(Array(range.prefix(9)))))
        case 22: return Recipe("case", written(Gen<Direction>.case))
        case 23: return Recipe("option set", written(Gen<Flags>.optionSet.map(\.rawValue)))
        case 24: return Recipe("options of \(small)", written(Gen.optionSet(of: Flags(rawValue: UInt16(small))).map(\.rawValue)))
        case 25: return Recipe("bit set \(range.lowerBound)", written(Gen<Int>.bitSet(mask: range.lowerBound)))
        case 26:
            let span = Duration.seconds(range.lowerBound)...Duration.milliseconds(range.upperBound * 1000 + 1)
            return Recipe("duration \(span)", written(Gen.duration(in: span)))
        case 27: return Recipe("date from \(year)", written(Gen.date(inYear: year...2010).map(\.timeIntervalSince1970)))
        case 28: return Recipe("time from \(year)", written(Gen.dateTime(inYear: year...2010).withoutShrink().map(\.timeIntervalSince1970)))
        case 29: return Recipe("vector", written(Gen.float(in: 0...1).simd3))
        case 30: return Recipe("unit vector", written(Gen<SIMD4<Double>>.unitVector))
        case 31: return Recipe("result", written(Gen.int(in: range).asResult(withFailure: Gen.int(in: 0...9).map { _ in Broken() })))
        case 32:
            return Recipe(
                "own generator and own smaller values",
                written(Generator(run: { source in Int(truncatingIfNeeded: source.next() >> 50) }, shrink: { Halves(value: $0) }))
            )
        default:
            return Recipe("own generator", written(Generator { source in Int.random(in: range, using: &source) }))
        }
    }

    private static func combined(_ random: inout Random, depth: Int) -> Recipe {
        let part = Recipe(&random, depth: depth - 1)
        let other = Recipe(&random, depth: random.number(0...depth - 1))
        let count = count(&random)
        let property = Property(&random)
        let rate = Float(random.number(0...10)) / 10
        let (text, made) = (part.text, part.generator)
        switch random.number(0...9) {
        case 0, 1: return Recipe("array \(count) of (\(text))", written(made.array(of: count)))
        case 2: return Recipe("set \(count) of (\(text))", written(made.set(ofAtMost: count).map { $0.sorted() }))
        case 3:
            let pairs = zip(made, other.generator).dictionary(ofAtMost: count).map { made in
                made.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }
            }
            return Recipe("dictionary \(count) of (\(text)) to (\(other.text))", written(pairs))
        case 4: return Recipe("optional \(rate) of (\(text))", written(made.optional(valueRate: rate)))
        case 5: return Recipe("(\(text)) and (\(other.text))", written(zip(made, other.generator)))
        case 6:
            let three = zip(made, other.generator, Gen.int(in: 0...50))
            return Recipe("(\(text)), (\(other.text)) and a number", written(three))
        case 7: return Recipe("pair of (\(text))", written(made.pair))
        case 8:
            return Recipe("(\(text)) or its length when it \(property.text)", written(made.map { property.fails($0) ? "\($0.count)" : $0 }))
        default:
            return Recipe("(\(text)) without shrinking", written(made.withoutShrink()))
        }
    }
}
