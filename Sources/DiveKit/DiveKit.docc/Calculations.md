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
    at: 99)
```

Use ``GasCalculator/bestBlend(for:partialPressure:)``, ``GasCalculator/maximumOperatingDepth(for:in:)``, and ``GasCalculator/equivalentAirDepth(for:with:)`` for planning calculations. For an example, see <doc:GasBlends#Find-the-Best-Blend>.

## Gas Consumption Calculations

``GasCalculator/surfaceAirConsumption(at:for:start:end:)`` calculates a
surface air consumption (SAC) rate, the tank pressure used per minute at the
surface, from the pressure used at a depth.

```swift
let surfaceAirConsumption = try gasCalculator.surfaceAirConsumption(
    at: 66,
    for: 30,
    start: 3000,
    end: 1500)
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
    with: aluminum80)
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

The volume from a liter tank is at 1 bar, which is about 1.3% more than at one atmosphere. That alone makes RMV about 1.3% higher than for the same tank described in cubic feet.

## Buoyancy Calculations

``BuoyancyCalculator`` calculates object buoyancy and volume.

```swift
let buoyancyCalculator = BuoyancyCalculator(configuration: configuration)

let buoyancy = try buoyancyCalculator.buoyancyOfObject(
    weighing: 10,
    andDisplacing: 12)
```

Weight and volume inputs must be nonnegative.

The result depends on the configuration's water, because salt water weighs more
than fresh water. An object that is neutral in fresh water floats in salt water.

```swift
let diver = Object(weight: 100, volume: 100)

let freshWaterCalculator = BuoyancyCalculator(
    configuration: Configuration(units: .metric, water: .fresh))
let saltWaterCalculator = BuoyancyCalculator(
    configuration: Configuration(units: .metric, water: .salt))

let freshWaterBuoyancy = try freshWaterCalculator.buoyancy(of: diver) // neutral
let saltWaterBuoyancy = try saltWaterCalculator.buoyancy(of: diver) // positive, 2.5 kg
```

Switch over the result to respond to each case. The associated value is always a
magnitude, in the weight unit of the configuration.

```swift
switch saltWaterBuoyancy.result {
    case .positive(let force):
        print("Floats with \(Mass(force).formatted(.mass(.kilograms, style: .short))) of lift")
    case .negative(let force):
        print("Sinks with \(Mass(force).formatted(.mass(.kilograms, style: .short))) of weight")
    case .neutral:
        print("Neither floats nor sinks")
}
```

## Convert Units

Convert a result to another unit with ``/DiveKitCore/DecimalResult/converted(to:)``. The converted result carries its new unit.

```swift
let metricCalculator = GasCalculator(
    configuration: Configuration(units: .metric, water: .salt))
let maximumDepth = try metricCalculator.maximumOperatingDepth(
    for: 1.4,
    in: .enrichedAir(0.32))

let feet = maximumDepth.result.converted(to: .feet) // 33.75 m is 110.7 ft
```

A `Depth`, `Mass`, `Pressure`, `Volume`, or `Rate` does not store a unit, so state the one it is in. Use this to convert a value that someone enters, before passing it to a calculator.

```swift
let fillPressure = Pressure(3000).converted(from: .psi, to: .bar) // 206.8 bar
let consumption = Rate<Pressure>(25).converted(
    from: .perMinute(.psi),
    to: .perMinute(.bar)) // 1.7 bar/min
```

A partial pressure is always in atmospheres. To show it in another unit, convert it as a `Pressure`.

```swift
let oxygenPressure = Pressure(partialPressure.result.value)
    .converted(from: partialPressure.result.unit, to: .bar)
```

Conversion changes only the number and its unit:

- **Water models still differ.** Metric salt water uses 10 m per atmosphere and imperial salt water 33 ft. A depth of 99 ft is 4 atmospheres with an imperial configuration, but 4.02 atmospheres when it is converted to meters for a metric one. Fresh water differs in the same direction. A maximum operating depth in feet that is converted to meters can therefore exceed its oxygen limit in a metric configuration. Calculate and check a limit with the same configuration, and convert it only for display.
- **Tank sizes are not plain volumes.** Liters describe a tank's water capacity and cubic feet its gas capacity at the rated pressure, so a converted `Tank.Size` volume describes a different tank. Calculators accept either kind of tank without conversion.
- **Buoyancy has no unit of its own.** The force is in the weight unit of the configuration. Wrap it in a `Mass` to convert it.

Formatting a value does not convert it. See <doc:Localization>.

For a step-by-step example, see <doc:ConvertBetweenUnits>.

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

### Unit Conversion

- ``/DiveKitCore/DecimalResult/converted(to:)``
- ``/DiveKitCore/DecimalResultRepresentable/converted(from:to:)``
- ``/DiveKitCore/UnitRepresentable``

### Gas Consumption

- ``/DiveKitCore/Tank``
- ``/DiveKitCore/Tank/Size``
