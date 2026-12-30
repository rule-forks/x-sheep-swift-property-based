# x-sheep-swift-property-based

A fork of [x-sheep/swift-property-based](https://github.com/x-sheep/swift-property-based) 2.1.0: its API over rule.codes' packages. Not affiliated with x-sheep.

The original is the work of x-sheep, under the MIT licence, and is available at the link above. Its code in this fork keeps that licence and its notice (`LICENSE-MIT`). A part of it is under the ISC licence (`LICENSE-ISC`). rule.codes' own code is under the AGPL 3.0 only, so the package as a whole is under the AGPL 3.0 (`LICENSE`), or under the [commercial licence](https://rule.codes/licence), which is not on sale yet.

The API of [PropertyBased](https://github.com/x-sheep/swift-property-based) 2.1.0, over rule.codes: tests that run on many random values, and that reduce a failing value to a small one.

Code that is written against the original builds against this package when its manifest changes the lines below. The module is still `PropertyBased`, the original's own tests pass against it, and a seed written down for the original gives the same values here.

| The original's name | What gives it here |
|---|---|
| `propertyCheck`: the search for the smallest value that still fails | [arbitrary](https://github.com/rule-codes/arbitrary), in place of the original's loop |
| `zip` and `Shrink.Tuple`: the smaller values of several values together | [arbitrary](https://github.com/rule-codes/arbitrary) |
| `.fixedSeed("…")`, `Xoshiro.currentSeed`: a seed as text | [ietf-rfc-4648](https://github.com/rule-codes/ietf-rfc-4648), in place of Foundation |
| `Xoshiro`, `Gen` and the order in which values are drawn | the original's code, so that its seeds keep their values |
| the other `Shrink` sequences, `Generator`, the traits | the original's code: users iterate, extend and name these types |

```swift
// The original
.package(url: "https://github.com/x-sheep/swift-property-based.git", from: "2.1.0")
.product(name: "PropertyBased", package: "swift-property-based")

// This fork
.package(url: "https://github.com/rule-forks/x-sheep-swift-property-based", branch: "main")
.product(name: "PropertyBased", package: "x-sheep-swift-property-based")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, so the `package:` name changes in every product the manifest takes from it.

Where another dependency still takes the original, the root package also sets a mirror, with the original's URL exactly as that dependency writes it, `.git` included:

```sh
swift package config set-mirror --original https://github.com/x-sheep/swift-property-based.git --mirror https://github.com/rule-forks/x-sheep-swift-property-based
```

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27. No rule.codes package depends on this one.

`rule codes fork input` gives both packages the same input, made from a seed by `Tests/Same Input`, and finds the one difference below.

## What differs from PropertyBased 2.1.0

- input `a seed with its padding in another place`: a seed's text ends here in the one `=` that RFC 4648 asks for. Foundation also reads a text with an `=` too many or before the last character, which the original never writes.

## Notice

The names, the tests and the code marked above as the original's are Lennard Sprong's, with portions of Point-Free, Inc., under the MIT licence in `LICENSE-MIT`. One step of `Xoshiro` is adapted from Matt Gallagher's CwlUtils, under the ISC licence in `LICENSE-ISC`. Each file that comes from Point-Free or CwlUtils keeps its notice.

## License

- rule.codes' own code: the AGPL 3.0 only (`LICENSE`), or the [commercial licence](https://rule.codes/licence), which is not on sale yet.
- The original's code: the MIT licence (`LICENSE-MIT`).
- A part of the original: the ISC licence (`LICENSE-ISC`).
