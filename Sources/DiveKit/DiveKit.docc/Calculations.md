# Calculations

Use calculators to produce typed results with the configuration that produced them.

## Overview

Each calculator owns a `Configuration`. Methods return `Calculation` values so callers can keep the numeric result and the units used to produce it together.

```swift
import DiveKit

let configuration = Configuration(units: .imperial, water: .fresh)
let physicsCalculator = PhysicsCalculator(configuration: configuration)

let gaugePressureCalculation = try physicsCalculator.gaugePressure(at: 66)
```

## Physics Calculations

``PhysicsCalculator`` performs pressure and air-volume calculations.

```swift
let absolutePressure = try physicsCalculator.atmospheresAbsolute(at: 99)
let compressedVolume = try physicsCalculator.airVolumeFromSurface(to: 99, with: 80)
let surfaceVolume = try physicsCalculator.airVolumeToSurface(from: 99, with: 20)
let pressureChange = try physicsCalculator.pressureChange(from: 33, to: 99)
```

`Depth` and `Volume` inputs must be nonnegative. When validation fails, these APIs throw `DiveKit.Error`.

## Gas Calculations

``GasCalculator`` performs gas planning and gas consumption calculations.

```swift
let gasCalculator = GasCalculator(configuration: configuration)
let oxygen = try FractionalPressure(of: Oxygen(), fractionalPressure: 0.32)

let partialPressure = try gasCalculator.partialPressure(
    of: oxygen,
    at: 99,
    using: physicsCalculator)
```

Use ``GasCalculator/bestBlend(for:partialPressure:using:)``, ``GasCalculator/maximumOperatingDepth(for:in:)``, and ``GasCalculator/equivalentAirDepth(for:with:)`` for planning calculations.

## Gas Consumption Calculations

``GasCalculator/surfaceAirConsumption(at:for:start:end:using:)`` calculates a
surface air consumption (SAC) rate, the tank pressure used per minute at the
surface, from the pressure used at a depth.

```swift
let surfaceAirConsumption = try gasCalculator.surfaceAirConsumption(
    at: 66,
    for: 30,
    start: 3000,
    end: 1500,
    using: physicsCalculator)
```

Respiratory minute volume (RMV) is the volume of gas used per minute at the
surface, so it also needs the size of the tank the pressure was drawn from.
`Tank.cubicFeet(_:ratedPressure:with:)` creates a tank rated by its surface gas
capacity and rated pressure.

```swift
let aluminum80 = Tank.cubicFeet(80, ratedPressure: 3000, with: .air)

let respiratoryMinuteVolume = try gasCalculator.respiratoryMinuteVolume(
    at: 66,
    for: 30,
    consuming: 1500,
    with: aluminum80,
    using: physicsCalculator)
```

Describe a liter tank by its internal water capacity with a `Tank.Size`. The
rated pressure of a liter tank does not affect RMV. `Tank(blend:size:)` also
accepts an unblended mix and throws `DiveKit.Error` if the mix fails blend
validation.

```swift
let steel12 = Tank(
    blend: try Blend.enrichedAir(0.32),
    size: Tank.Size(volume: 12, ratedPressure: 232, unit: .liters))
```

Each calculation converts the tank's units to the configuration's unit system,
so a liter tank works with an imperial configuration and a cubic-foot tank with
a metric one.

## Buoyancy Calculations

``BuoyancyCalculator`` calculates object buoyancy and volume.

```swift
let buoyancyCalculator = BuoyancyCalculator(configuration: configuration)

let buoyancy = try buoyancyCalculator.buoyancyOfObject(
    weighing: 10,
    andDisplacing: 12)
```

Weight and volume inputs must be nonnegative.

## Topics

### Calculator Types

- ``PhysicsCalculator``
- ``GasCalculator``
- ``BuoyancyCalculator``

### Calculator Protocols

- ``/DiveKitCore/PhysicsCalculating``
- ``/DiveKitCore/GasCalculating``
- ``/DiveKitCore/BuoyancyCalculating``

### Results

- ``/DiveKitCore/Calculation``
- ``/DiveKitCore/DecimalResult``
- ``/DiveKitCore/ResultRepresentable``
- ``/DiveKitCore/DecimalResultRepresentable``

### Gas Consumption

- ``/DiveKitCore/Tank``
- ``/DiveKitCore/Tank/Size``
