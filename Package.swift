// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DiveKit",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v13),
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "DiveKit",
            targets: [
                "DiveKit"
            ]),
        .library(
            name: "DiveKitMocks",
            targets: [
                "DiveKitMocks"
            ]),
        .executable(
            name: "catalog-sync",
            targets: [
                "catalog-sync"
            ]),
        .plugin(
            name: "DiveKitCatalogSyncPlugin",
            targets: [
                "DiveKitCatalogSyncPlugin"
            ])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0"),
        .package(url: "https://github.com/pointfreeco/swift-issue-reporting", from: "2.0.0"),
        .package(url: "https://github.com/SimplyDanny/SwiftLintPlugins", from: "0.63.2")
    ],
    targets: [
        .executableTarget(
            name: "catalog-sync",
            dependencies: [
                "DiveKitCatalogSyncCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ],
            path: "Sources/DiveKitCatalogSync"),
        .target(
            name: "DiveKitCatalogSyncCore"),
        .plugin(
            name: "DiveKitCatalogSyncPlugin",
            capability: .command(
                intent: .custom(
                    verb: "catalog-sync",
                    description: "Copy missing DiveKit string catalog keys into a host app catalog."),
                permissions: [
                    .writeToPackageDirectory(
                        reason: "This command creates or updates host app string catalogs.")
                ]),
            dependencies: [
                .target(name: "catalog-sync")
            ]),
        .target(
            name: "DiveKit",
            dependencies: [
                "DiveKitCore",
                "DiveKitInternal",
                "DiveKitLocalization"
            ]),
        .target(
            name: "DiveKitCore"),
        .target(
            name: "DiveKitInternal",
            dependencies: [
                "DiveKitCore"
            ]),
        .target(
            name: "DiveKitLocalization",
            dependencies: [
                "DiveKitCore",
                "DiveKitInternal"
            ],
            resources: [
                .process("Resources")
            ]),
        .target(
            name: "DiveKitMocks",
            dependencies: [
                "DiveKit",
                "DiveKitCore",
                "DiveKitLocalization",
                .product(name: "IssueReporting", package: "swift-issue-reporting")
            ]),
        .target(
            name: "DiveKitTestSupport",
            dependencies: [
                "DiveKit"
            ],
            path: "Tests/DiveKitTestSupport",
            plugins: [
                .plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")
            ]),
        .testTarget(
            name: "DiveKitCatalogSyncTests",
            dependencies: [
                "catalog-sync",
                "DiveKitCatalogSyncCore",
                "DiveKitTestSupport"
            ],
            plugins: [
                .plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")
            ]),
        .testTarget(
            name: "DiveKitTests",
            dependencies: [
                "DiveKit",
                "DiveKitLocalization",
                "DiveKitTestSupport"
            ],
            resources: [
                .process("Resources")
            ],
            plugins: [
                .plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")
            ]),
        .testTarget(
            name: "DiveKitMocksTests",
            dependencies: [
                "DiveKit",
                "DiveKitMocks",
                "DiveKitTestSupport"
            ],
            plugins: [
                .plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")
            ])
    ])
