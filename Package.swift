// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "x-sheep-swift-property-based",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "PropertyBased", targets: ["PropertyBased"])
    ],
    traits: [
        .default(enabledTraits: ["EnableShrinking"]),
        .trait(
            name: "EnableShrinking",
            description:
                "This trait enables the shrinker by default. Regardless of this trait being set, you can use the shrinking() TestTrait to enable/disable the shrinker on a case-by-case basis."
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/arbitrary", branch: "main"),
        .package(url: "https://github.com/rule-codes/binary", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4648", branch: "main"),
    ],
    targets: [
        .target(
            name: "PropertyBased",
            dependencies: [
                .product(name: "Arbitrary", package: "arbitrary"),
                .product(name: "Binary", package: "binary"),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648"),
            ]
        ),
        .testTarget(
            name: "PropertyBasedTests",
            dependencies: [.target(name: "PropertyBased")],
            exclude: ["ZipTests.swift.gyb"]
        ),
        .testTarget(
            name: "PropertyBased Fork Tests",
            dependencies: [.target(name: "PropertyBased")]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro, .test].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
