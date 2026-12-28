# DiveKit

<p align="center">
<img src="https://raw.githubusercontent.com/jaytrisw/DiveKit/develop/DiveKit-Logo.png" alt="drawing" width="450"/>
</p>

[![Swift](https://img.shields.io/badge/Swift-6.3-clear?labelColor=343434&color=de5d43)](https://img.shields.io/badge/Swift-6.3-clear?labelColor=343434&color=de5d43)
[![Swift Package Manager](https://img.shields.io/badge/Swift_Package_Manager-Compatible-clear?labelColor=343434&color=de5d43
)](https://img.shields.io/badge/Swift_Package_Manager-Compatible-clear?labelColor=343434&color=de5d43)

[![Build Status](https://github.com/jaytrisw/DiveKit/workflows/CI/badge.svg)](https://github.com/jaytrisw/DiveKit/actions/workflows/ci.yml)
[![Build Status](https://app.bitrise.io/app/888b1200-4cd1-4e34-a305-0ab610355179/status.svg?token=QZtC4sYSLTadUfRmuxzzmQ&branch=main)](https://app.bitrise.io/app/888b1200-4cd1-4e34-a305-0ab610355179)
[![CodeFactor](https://www.codefactor.io/repository/github/jaytrisw/divekit/badge)](https://www.codefactor.io/repository/github/jaytrisw/divekit)
[![Codecov.io](https://codecov.io/github/jaytrisw/DiveKit/graph/badge.svg?token=NOoje9nTQv)](https://codecov.io/github/jaytrisw/DiveKit)

DiveKit is a Swift package for common recreational diving calculations: pressure and gas volume, partial pressure, blend planning, gas consumption, and buoyancy. It works in metric and imperial units and in fresh and salt water. Inputs are typed values, results carry their units, and invalid input throws `DiveKit.Error`.

> [!WARNING]
> DiveKit's calculations have not been validated for planning real dives. Do not use them as a substitute for a dive computer, published tables, or training. See [Limitations](Sources/DiveKit/DiveKit.docc/DiveKit.md#limitations).

## Installation

DiveKit supports macOS 13 and iOS 16 or later. Add the package to the dependencies in `Package.swift`, then add the `DiveKit` product to each target that uses it:

```swift
dependencies: [
    .package(url: "https://github.com/jaytrisw/DiveKit", from: "1.0.0")
],
targets: [
    .target(
        name: "App",
        dependencies: [
            .product(name: "DiveKit", package: "DiveKit")
        ])
]
```

In an Xcode project, choose File > Add Package Dependencies and enter the same URL.

## Usage

Create a configuration, choose a calculator, and call a calculation:

```swift
import DiveKit

let configuration = Configuration(units: .metric, water: .salt)
let calculator = GasCalculator(configuration: configuration)

let maximumDepth = try calculator.maximumOperatingDepth(
    for: 1.4,
    in: .enrichedAir(0.32))

print(maximumDepth.result.value) // 33.75
print(maximumDepth.result.unit) // meters
```

To learn more, read the articles:

- [Getting Started](Sources/DiveKit/DiveKit.docc/GettingStarted.md)
- [Calculations](Sources/DiveKit/DiveKit.docc/Calculations.md)
- [Gas Blends](Sources/DiveKit/DiveKit.docc/GasBlends.md)
- [Localization](Sources/DiveKit/DiveKit.docc/Localization.md)
- [Errors](Sources/DiveKit/DiveKit.docc/Errors.md)
- [Logging](Sources/DiveKit/DiveKit.docc/Logging.md)
- [Experimental APIs](Sources/DiveKit/DiveKit.docc/ExperimentalAPIs.md), such as decompression schedules and oxygen exposure

To read them with the tutorials and the API reference, run `Scripts/build-documentation.sh`, which explains how to preview the result.

## Testing With Mocks

The `DiveKitMocks` product has mocks of DiveKit's calculators and models. They return what a test chooses, and record the input, output, and number of calls. Add it to a test target:

```swift
import DiveKit
import DiveKitMocks

let mock = GasCalculatorMock(configuration: configuration)

given(mock)
    .maximumOperatingDepth(for: .value(1.4), in: .any)
    .willReturn(.mock(12, unit: .meters, configuration: configuration))

let planner = DivePlanner(calculator: mock) // Takes `any GasCalculating`.
try planner.planDive()

verify(mock)
    .maximumOperatingDepth(for: .value(1.4), in: .any).called(.once)
```

See [DiveKitMocks](Sources/DiveKitMocks/DiveKitMocks.docc/DiveKitMocks.md) for the rest.

## Development

Run SwiftLint with the Swift Package plugin:

```sh
swift package plugin --allow-writing-to-package-directory swiftlint --strict
```

SwiftLint also runs on the test targets during builds, through the package build-tool plugin. The first local Xcode build may ask for the `SwiftLintBuildToolPlugin` to be trusted and enabled. The library and `catalog-sync` targets do not use that plugin, because it would also lint them in every app that builds DiveKit. Run the command above to check them.

Run the macOS test plan:

```sh
xcodebuild test \
  -skipPackagePluginValidation \
  -scheme DiveKit \
  -destination 'platform=macOS' \
  -testPlan DiveKit
```

The test plan does not include the `catalog-sync` tests. Run them separately:

```sh
swift test --filter DiveKitCatalogSyncTests
```

Check that the code in the DocC tutorials still compiles and runs:

```sh
Scripts/check-tutorials.sh
```

## String Catalog Sync

DiveKit includes a command plugin for copying missing library localization keys into a host app string catalog:

```sh
swift package plugin \
  --package divekit \
  --allow-writing-to-package-directory \
  catalog-sync \
  --target Sources/App/Resources/Localizable.xcstrings
```

In Xcode, run the plugin from the host project or target, then add the host app catalog path as an argument. The Xcode wrapper accepts a bare `.xcstrings` path as the target catalog, so the argument can be just:

```sh
/path/to/HostApp/Localizable.xcstrings
```

This is a missing-key sync, not a full catalog reconciliation. On first run, when the target catalog does not exist, the tool copies DiveKit's catalog to the target path. On later runs, it only adds keys that are missing from the host catalog. Existing host keys are left untouched so apps can override DiveKit's default strings or add their own translations.

In strings that include a value, such as `%.3f ft`, keep `%.3f` exactly. DiveKit replaces that number with the value at the requested precision, and another number format can cause the precision to be ignored. To change the number of decimals, use `.precision(_:)` on the format style instead.

Because existing keys are preserved, the tool does not update host catalog entries when DiveKit changes a default translation, adds plural variants to an existing key, or adds a new localization to an existing key. Review those existing entries manually when adopting new DiveKit releases.

When the target catalog is outside the package directory, allow writes to that directory explicitly:

```sh
swift package plugin \
  --package divekit \
  --allow-writing-to-package-directory \
  --allow-writing-to-directory /path/to/HostApp \
  catalog-sync \
  --target /path/to/HostApp/Localizable.xcstrings
```

Preview changes without writing:

```sh
swift package plugin \
  --package divekit \
  --allow-writing-to-package-directory \
  catalog-sync \
  --target Sources/App/Resources/Localizable.xcstrings \
  --dry-run
```

`catalog-sync` locates DiveKit's package catalog automatically.

For Xcode projects without a `Package.swift`, run the executable from Xcode's package checkout instead. Build the project or resolve packages first, then find the checkout:

```sh
find ~/Library/Developer/Xcode/DerivedData \
  -type d \
  -path '*/SourcePackages/checkouts/DiveKit' \
  -print
```

Use the printed path as `DIVEKIT_CHECKOUT`:

```sh
DIVEKIT_CHECKOUT=/path/from/find/SourcePackages/checkouts/DiveKit

swift run --package-path "$DIVEKIT_CHECKOUT" catalog-sync \
  --target /path/to/HostApp/Localizable.xcstrings
```

When developing DiveKit itself, the underlying executable can also be run directly with `swift run catalog-sync`.
