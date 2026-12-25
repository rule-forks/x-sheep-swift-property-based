import Foundation
import PropertyBased

struct Trial: Sendable {
    let seed: (UInt64, UInt64, UInt64, UInt64)
    var spelled: String
    let recipe: Recipe
    let property: Property
    let limit: Int
    let first: Int
    let second: Int
    let values: [Int]

    init(_ random: inout Random) {
        seed = (random.next(), random.next(), random.next(), random.next())
        spelled = Self.spelled(Xoshiro(seed: seed).currentSeed, &random)
        recipe = Recipe(&random, depth: random.number(0...2))
        property = Property(&random)
        limit = random.number(0...5)
        first = Self.number(&random)
        second = Self.number(&random)
        values = (0..<random.number(0...6)).map { _ in Self.number(&random) }
    }

    var text: String {
        "seed \(seed) written \(spelled.debugDescription); \(recipe.text); \(property.text); limit \(limit); numbers \(first) \(second) \(values)"
    }

    static let causes: [(name: String, without: (Trial) -> Trial)] = [
        (
            "a seed with its padding in another place",
            { trial in
                var changed = trial
                let characters = trial.spelled.filter { $0 != "=" }
                if characters.count == 43 { changed.spelled = characters + "=" }
                return changed
            }
        )
    ]

    private static func number(_ random: inout Random) -> Int {
        switch random.number(0...5) {
        case 0: random.pick([0, 1, -1, 2, .max, .min, .max - 1, .min + 1])
        case 1: Int(truncatingIfNeeded: random.next())
        case 2: random.number(-10...10)
        default: random.number(-2000...2000)
        }
    }

    private static func spelled(_ seed: String, _ random: inout Random) -> String {
        guard random.chance(60) else { return seed }
        var characters = Array(seed)
        let place = random.number(0...characters.count - 1)
        switch random.number(0...7) {
        case 0: characters.insert(random.pick([" ", "\n", "=", "A", "é"]), at: place)
        case 1: characters.remove(at: place)
        case 2: characters[place] = random.pick(["-", "_", "=", "+", "/", "z", "\0"])
        case 3: characters[42] = random.pick(Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"))
        case 4: characters.swapAt(42, 43)
        case 5: characters += characters.prefix(random.pick([4, 44]))
        case 6: characters.removeLast(random.number(1...characters.count))
        default: characters.append(random.pick([" ", "\n", "=", "\r"] as [Character]))
        }
        return String(characters)
    }
}

struct Unreadable: Error {}

extension Trial {
    func read() throws -> String {
        guard var generator = Xoshiro(seed: spelled) else { throw Unreadable() }
        let state = generator.currentState
        return "\(state) \(generator.currentSeed) \(generator.next()) \(generator.currentSeed)"
    }

    func draws() -> String {
        var generator = Xoshiro(seed: seed)
        let values = (0..<12).map { _ in recipe.generator.run(using: &generator) }
        return "\(values) then \(generator.currentSeed)"
    }

    func limited() throws -> String {
        var generator = Xoshiro(seed: seed)
        let property = property
        let chosen = recipe.generator.filter { property.fails($0) }
        var given: [String] = []
        do {
            for _ in 0..<4 { given.append(try chosen.run(using: &generator, limit: limit)) }
        } catch {
            throw Refusal(given: given + [generator.currentSeed], error: error)
        }
        return "\(given) then \(generator.currentSeed)"
    }

    func numbers() -> String {
        let (low, high) = (min(first, second), max(first, second))
        func whole<Integer: FixedWidthInteger>(_: Integer.Type) -> [String] {
            let (value, bound) = (Integer(truncatingIfNeeded: first), Integer(truncatingIfNeeded: second))
            let range = min(value, bound)...max(value, bound)
            return [
                "\(Array(value.shrink(towards: bound)))", "\(Array(bound.shrink(within: range)))",
                "\(Array(value.shrink(within: range.lowerBound..., towards: bound)))", "\(Array(value.shrink(within: ...range.upperBound)))",
                "\(Array(Shrink.Bitwise(value)))",
            ]
        }
        func broken<Number: BinaryFloatingPoint>(_: Number.Type) -> [String] {
            let (value, bound) = (Number(first) / 7, Number(second) / 3)
            let range = min(value, bound)...max(value, bound)
            return [
                "\(Array(value.shrink(towards: bound).prefix(300)))", "\(Array(bound.shrink(within: range).prefix(300)))",
                "\(Array(value.shrink(within: ...bound).prefix(300)))", "\(Array(value.shrink(within: bound...).prefix(300)))",
                "\(Array(Number.infinity.shrink(towards: value).prefix(20)))", "\(Array(Number.nan.shrink(towards: value)))",
            ]
        }
        let times = [true, false].map { "\(Array(Shrink.TruncateTime(Double(first) / 7, roundUp: $0).prefix(20)))" }
        let all: [[String]] = [
            whole(Int.self), whole(UInt.self), whole(Int8.self), whole(UInt16.self), whole(Int128.self), broken(Double.self), broken(Float.self),
            times, ["\(low) \(high)"],
        ]
        return all.joined().joined(separator: "\n")
    }

    func collections() -> String {
        let least = limit
        let bound = second
        let nearer = { @Sendable (value: Int) in value.shrink(towards: bound) }
        let shorter = { @Sendable (text: String) in text.indices.lazy.map { String(text[..<$0]) } }
        let fewer = { @Sendable (values: [Int]) in Shrink.omitSingleElement(from: values, lowerBound: least) }
        let arrays = Shrink.shrinkArray(values, shrinker: nearer, lowerBound: least)
        let pairs = Shrink.shrinkTuple((first, "\(second)", values), shrinkers: nearer, shorter, fewer)
        let none = Shrink.WithNil(values.first.map(nearer))
        let joined = values.append(values.isEmpty ? nil : values.reversed())
        let kept = Shrink.omitSingleElement(from: Set(values), lowerBound: least).map { $0.sorted() }.sorted { "\($0)" < "\($1)" }
        return "\(Array(arrays))\n\(Array(pairs))\n\(Array(none))\n\(Array(joined))\n\(kept)"
    }
}
