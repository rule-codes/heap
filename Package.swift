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
        .library(name: "Heap", targets: ["Heap"])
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
        .package(url: "https://github.com/rule-codes/buffer", branch: "main", traits: ["Linear"]),
        .package(
            url: "https://github.com/rule-codes/storage",
            branch: "main",
            traits: ["Memory"]
        ),
        .package(url: "https://github.com/rule-codes/memory", branch: "main"),

        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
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

                .product(name: "Memory Allocator", package: "memory"),
                .product(name: "Memory Allocator Protocol", package: "memory"),

                .product(name: "Index", package: "index"),
            ]
        ),

        .testTarget(
            name: "Heap Tests",
            dependencies: [
                .target(name: "Heap"),
                .product(name: "Buffer Test Support", package: "buffer"),
                .product(name: "Index Test Support", package: "index"),
            ]
        ),

        .testTarget(
            name: "Decision Heap Integration Tests",
            dependencies: [
                .target(name: "Heap"), .product(name: "Cardinal", package: "cardinal"), .product(name: "Ordinal", package: "ordinal"), .product(name: "Tagged", package: "tagged"),
                .product(name: "Index", package: "index"), .product(name: "Storage", package: "storage"), .product(name: "Store", package: "store"),
                .product(name: "Buffer", package: "buffer"),
            ],
            path: "Tests/Decision Heap Integration Tests"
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
