//// Adapted from https://github.com/pointfreeco/swift-gen
//// Copyright (c) 2019 Point-Free, Inc. MIT License

extension Gen where Value == UnicodeScalar {
    @inlinable
    public static func unicodeScalar(
        in range: ClosedRange<UnicodeScalar>
    ) -> Generator<
        UnicodeScalar, Shrink.None<UInt32>
    > {
        return Gen<UInt32>
            .value(in: range.lowerBound.value...range.upperBound.value)
            .withoutShrink()
            .map { value in
                guard let scalar = UnicodeScalar(value) else {
                    preconditionFailure("U+\(String(value, radix: 16, uppercase: true)) is a surrogate, not a Unicode scalar")
                }
                return scalar
            }
    }
}

extension Gen where Value == Character {
    @inlinable
    public static func character(in range: ClosedRange<Character>) -> Generator<Character, Shrink.None<UInt32>> {
        return Gen<UnicodeScalar>
            .unicodeScalar(in: range.scalars)
            .map(Character.init)
    }

    public static let number = Gen.character(in: "0"..."9")

    public static let uppercaseLetter = Gen.character(in: "A"..."Z")

    public static let lowercaseLetter = Gen.character(in: "a"..."z")

    public static let letter = Gen<Character?>
        .element(of: Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ") as [Character])
        .compactMap { $0 }

    public static let letterOrNumber = Gen<Character?>
        .element(
            of: Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") as [Character]
        )
        .compactMap { $0 }

    public static let ascii = Gen<UInt8>.value(in: 0...127)
        .map { Character(UnicodeScalar($0)) }

    public static let latin1 = Gen<UInt8>.value(in: 0...255)
        .map { Character(UnicodeScalar($0)) }
}

extension Generator where ResultValue == Character {
    @inlinable
    public func string(of count: ClosedRange<Int>) -> Generator<String, ArrayShrink> {
        return self.array(of: count).map { String($0) }
    }

    @inlinable
    public func string(of count: Int) -> Generator<String, ArrayShrink> {
        return string(of: count...count)
    }
}

extension ClosedRange where Bound == Character {
    @usableFromInline var scalars: ClosedRange<Unicode.Scalar> {
        lowerBound.scalar(\.first)...upperBound.scalar(\.last)
    }
}

extension Character {
    func scalar(_ chosen: (UnicodeScalarView) -> Unicode.Scalar?) -> Unicode.Scalar {
        guard let scalar = chosen(unicodeScalars) else {
            preconditionFailure("A character has at least one Unicode scalar")
        }
        return scalar
    }
}
