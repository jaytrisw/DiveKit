// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DiveApp",
    platforms: [.macOS(.v13), .iOS(.v16)],
    dependencies: [
        .package(url: "https://github.com/jaytrisw/DiveKit", from: "1.0.0")
    ],
    targets: [
        .target(
            name: "DiveApp",
            dependencies: [
                .product(name: "DiveKit", package: "DiveKit")
            ]),
        .testTarget(
            name: "DiveAppTests",
            dependencies: [
                "DiveApp",
                .product(name: "DiveKitMocks", package: "DiveKit")
            ])
    ])
