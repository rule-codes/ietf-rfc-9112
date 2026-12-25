// swift-tools-version: 6.4

// The fuzz targets of this package, in a package of their own so that no user of it resolves or builds them. The
// shared CI workflow of rule-codes/.github builds and runs every target under Sources, with the address sanitizer
// and libFuzzer, from the seeds in Fixtures/<target>.

import PackageDescription

let names = ["Fuzz Request Head", "Fuzz Chunked Body", "Fuzz Field"]

let package = Package(
    name: "fuzz",
    platforms: [.macOS(.v27)],
    dependencies: [
        .package(path: "../..", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/stream", branch: "main"),
    ],
    targets: [
        .target(
            name: "Fuzz Support",
            dependencies: [
                .product(name: "IETF RFC 9112", package: "ietf-rfc-9112"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Stream", package: "stream"),
            ],
            path: "Support"
        )
    ] + names.map { name in
        .executableTarget(
            name: name,
            dependencies: [
                "Fuzz Support",
                .product(name: "IETF RFC 9112", package: "ietf-rfc-9112"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
            ],
            path: "Sources/\(name)",
            // libFuzzer holds main; the target gives it LLVMFuzzerTestOneInput. It is linked here and not by
            // `swift build --sanitize=fuzzer`, which also links it into the macro plugins of the build.
            swiftSettings: [.unsafeFlags(["-parse-as-library"])],
            linkerSettings: [.unsafeFlags(["-sanitize=fuzzer"])]
        )
    },
    swiftLanguageModes: [.v6]
)
