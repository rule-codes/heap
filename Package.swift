// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "heap",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Heap", targets: ["Heap"]),
        .library(name: "Heap Bucket", targets: ["Heap Bucket"]),
        .library(name: "Heap Double Ended", targets: ["Heap Double Ended"]),
    ],
    traits: [
        .trait(name: "Bitset", description: "Heap Bucket: a bucket queue over a small bounded key, over Bitset")
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/store",
            branch: "main"
        ),

        .package(
            url: "https://github.com/rule-codes/index",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/buffer", branch: "main", traits: ["Linear", "Ring"]),
        .package(
            url: "https://github.com/rule-codes/storage",
            branch: "main",
            traits: ["Memory"]
        ),
        .package(url: "https://github.com/rule-codes/memory", branch: "main"),

        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/bitset", branch: "main"),
    ],
    targets: [

        .target(
            name: "Heap",
            dependencies: [

                .product(name: "Store", package: "store"),
                .product(name: "Buffer", package: "buffer"),

                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Memory", package: "memory"),

                .product(name: "Index", package: "index"),
            ]
        ),

        .testTarget(
            name: "Heap Tests",
            dependencies: [
                .target(name: "Heap"),
                .product(name: "Buffer Test Support", package: "buffer"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Random", package: "random"),
            ]
        ),

        .target(
            name: "Heap Bucket",
            dependencies: [
                .target(name: "Heap"),
                .product(name: "Buffer Ring", package: "buffer", condition: .when(traits: ["Bitset"])),
                .product(name: "Bitset", package: "bitset", condition: .when(traits: ["Bitset"])),
            ]
        ),

        .testTarget(
            name: "Heap Bucket Tests",
            dependencies: [
                .target(name: "Heap Bucket"),
                .product(name: "Random", package: "random", condition: .when(traits: ["Bitset"])),
            ]
        ),

        .target(
            name: "Heap Double Ended",
            dependencies: [
                .target(name: "Heap"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Index", package: "index"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Store", package: "store"),
            ]
        ),

        .testTarget(
            name: "Heap Double Ended Tests",
            dependencies: [
                .target(name: "Heap Double Ended"),
                .product(name: "Buffer Test Support", package: "buffer"),
                .product(name: "Index", package: "index"),
            ]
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
