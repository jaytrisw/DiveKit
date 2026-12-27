# Getting Started

Create a configuration, choose a calculator, and work with typed results.

## Overview

DiveKit calculations are built around three ideas:

- A `Configuration` supplies units and water behavior.
- Calculators perform domain-specific work.
- A `Calculation` stores both the result and the configuration that produced it.

## Add DiveKit to a Package

DiveKit is distributed with Swift Package Manager and supports macOS 13 and iOS 16 or later. Add the package to the dependencies in `Package.swift`, then add the `DiveKit` product to each target that uses it.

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

## Create a Configuration

Use a unit system and water model to create a configuration.

```swift
import DiveKit

let configuration = Configuration(units: .metric, water: .salt)
```

Use `.metric` for meters, kilograms, bar, and liters. Use `.imperial` for feet, pounds, PSI, and cubic feet.

## Run a Calculation

Create a calculator with the configuration and call a calculation method.

```swift
let physicsCalculator = PhysicsCalculator(configuration: configuration)
let pressure = try physicsCalculator.atmospheresAbsolute(at: 30)

print(pressure.result.value)
print(pressure.result.unit)
```

The result is typed. For example, `atmospheresAbsolute(at:)` returns a `Calculation` whose result is a `DecimalResult` of `Pressure`.

## Handle Errors

Throwing DiveKit APIs throw `DiveKit.Error`.

```swift
do {
    let pressure = try physicsCalculator.gaugePressure(at: -10)
    print(pressure.result.value)
} catch {
    // `error` is already a `DiveKit.Error`.
    print(error.localizedDescription)
}
```

Use the error cases to inspect validation failures programmatically.

## Format Values

Use localization format styles to render values with localized units.

```swift
let depth = Depth(30)
let formattedDepth = depth.formatted(.depth(.meters, style: .short))
```

## Test With Mocks

Add the `DiveKitMocks` product to a test target to replace the calculators with mocks. A mock returns what the test chooses, and records the input, output, and number of calls.

```swift
import DiveKitMocks

let mock = PhysicsCalculatorMock(configuration: configuration)

given(mock)
    .atmospheresAbsolute(at: .any)
    .willReturn(.mock(4, unit: .atmospheres, configuration: configuration))
```

<doc:TestWithMocks> tests a small dive planner step by step.

## Topics

### Essentials

- ``/DiveKitCore/Configuration``
- ``/DiveKitCore/Calculation``
- ``/DiveKitCore/Error``

### Calculators

- ``PhysicsCalculator``
- ``GasCalculator``
- ``BuoyancyCalculator``

### Next Steps

- <doc:PlanANitroxDive>
- <doc:ConvertBetweenUnits>
- <doc:TrackOxygenExposure>
- <doc:LocalizeADiveApp>
- <doc:TestWithMocks>
- <doc:Calculations>
- <doc:GasBlends>
- <doc:Localization>
- <doc:Errors>
- <doc:Logging>
- <doc:ExperimentalAPIs>
