// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "ietf-rfc-9112",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "IETF RFC 9112", targets: ["IETF RFC 9112"]),
        .library(name: "IETF RFC 9112 Test Support", targets: ["IETF RFC 9112 Test Support"]),
    ],
    traits: [
        .trait(name: "Coder", description: "Wire coders for RFC 9112 types")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5322", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/ietf-rfc-9110",
            branch: "main",
            traits: [.trait(name: "Coder", condition: .when(traits: ["Coder"]))]
        ),
        .package(
            url: "https://github.com/rule-codes/coder",
            branch: "main",
            traits: [
                .trait(name: "Checkpoint", condition: .when(traits: ["Coder"])),
                .trait(name: "Choice", condition: .when(traits: ["Coder"])),
                .trait(name: "Either", condition: .when(traits: ["Coder"])),
                .trait(name: "IteratorLeaves", condition: .when(traits: ["Coder"])),
                .trait(name: "Map", condition: .when(traits: ["Coder"])),
                .trait(name: "Pair", condition: .when(traits: ["Coder"])),
                .trait(name: "Predicate", condition: .when(traits: ["Coder"])),
                .trait(name: "Repetition", condition: .when(traits: ["Coder"])),
                .trait(name: "Skip", condition: .when(traits: ["Coder"])),
            ]
        ),
        .package(url: "https://github.com/rule-codes/cursor", branch: "main"),
        .package(url: "https://github.com/rule-codes/stream", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/parser",
            branch: "main",
            traits: [
                .trait(name: "Always", condition: .when(traits: ["Coder"])),
                .trait(name: "Append", condition: .when(traits: ["Coder"])),
                .trait(name: "Choice", condition: .when(traits: ["Coder"])),
                .trait(name: "Either", condition: .when(traits: ["Coder"])),
                .trait(name: "Iterator", condition: .when(traits: ["Coder"])),
                .trait(name: "IteratorLeaves", condition: .when(traits: ["Coder"])),
                .trait(name: "Map", condition: .when(traits: ["Coder"])),
                .trait(name: "Pair", condition: .when(traits: ["Coder"])),
                .trait(name: "Predicate", condition: .when(traits: ["Coder"])),
                .trait(name: "Product", condition: .when(traits: ["Coder"])),
                .trait(name: "Repetition", condition: .when(traits: ["Coder"])),
                .trait(name: "Skip", condition: .when(traits: ["Coder"])),
            ]
        ),
        .package(
            url: "https://github.com/rule-codes/serializer",
            branch: "main",
            traits: [
                .trait(name: "Either", condition: .when(traits: ["Coder"])),
                .trait(name: "Map", condition: .when(traits: ["Coder"])),
                .trait(name: "Pair", condition: .when(traits: ["Coder"])),
                .trait(name: "Repetition", condition: .when(traits: ["Coder"])),
            ]
        ),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "IETF RFC 9112",
            dependencies: [
                .product(name: "IETF RFC", package: "ietf-rfc"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Coder"])),
                .product(name: "Cursor", package: "cursor", condition: .when(traits: ["Coder"])),
                .product(name: "Parser", package: "parser", condition: .when(traits: ["Coder"])),
                .product(name: "Serializer", package: "serializer", condition: .when(traits: ["Coder"])),
                .product(name: "Stream", package: "stream", condition: .when(traits: ["Coder"])),
                .product(
                    name: "Standard Library Extensions",
                    package: "standard-library-extensions",
                    condition: .when(traits: ["Coder"])
                ),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .target(
            name: "IETF RFC 9112 Test Support",
            dependencies: [.target(name: "IETF RFC 9112")],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "IETF RFC 9112 Tests",
            dependencies: [
                .target(name: "IETF RFC 9112"),
                .target(name: "IETF RFC 9112 Test Support"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["Coder"])),
                .product(name: "Cursor", package: "cursor", condition: .when(traits: ["Coder"])),
                .product(name: "Stream", package: "stream", condition: .when(traits: ["Coder"])),
                .product(name: "Stream Test Support", package: "stream", condition: .when(traits: ["Coder"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Coder"])),
            ],
            exclude: ["Fixtures"]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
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
