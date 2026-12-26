# Gas Blends

Build gas mixtures with fractional pressures and validate them before use.

## Overview

`Blend` uses a state marker to distinguish an incomplete or unvalidated mix from a validated mix.

- `Blend` in the `Unblended` state can be edited.
- `Blend` in the `Blended` state represents a mix that has passed blend validation.

## Build a Blend

Start with an empty unblended mix, add gases, and validate it.

```swift
let nitrox32 = try Blend<Unblended>()
    .adding(Oxygen(), pressure: 0.32)
    .filling(with: Nitrogen())
    .blend()
```

The total fractional pressure must equal `1`, within `1e-12` so that floating-point rounding in sums such as Tx 18/35 is accepted.

## Edit a Blend

An unblended mix can be changed in place with `add(_:pressure:)`,
`update(_:pressure:)`, and `fill(with:)`.

```swift
var mix = Blend<Unblended>()
try mix.add(Oxygen(), pressure: 0.21)
try mix.update(Oxygen(), pressure: 0.32)
try mix.fill(with: Nitrogen())

let nitrox32 = try mix.blend()
```

`add` throws `DiveKit.Error` if the blend already contains the gas, and
`update` throws if the blend does not contain it. Both throw if the fractional
pressure is not within `0...1`. `fill(with:)` sets the gas to whatever fraction
brings the total to `1`, replacing the gas's current fraction if the blend
already contains it.

`adding(_:pressure:)`, `updating(_:pressure:)`, and `filling(with:)` follow the
same rules but return a new blend, so they can be chained. The add and update
methods also accept a `FractionalPressure` in place of a gas and a pressure.

```swift
let nitrox36 = try mix
    .updating(Oxygen(), pressure: 0.36)
    .filling(with: Nitrogen())
    .blend()
```

Use `totalPressure` and `fractionalPressure(of:)` to inspect a mix before
blending it.

## Use Fractional Pressures

Create validated fractional pressures with `FractionalPressure(of:fractionalPressure:)`.

```swift
let oxygen = try FractionalPressure(of: Oxygen(), fractionalPressure: 0.21)
let nitrogen = try FractionalPressure(of: Nitrogen(), fractionalPressure: 0.79)

let air = try Blend<Unblended>(oxygen, nitrogen).blend()
```

Fractional pressure values must be within `0...1`.

## Use Preset Blends

Use `Blend.air` for standard air or `Blend.enrichedAir(_:)` for enriched-air mixes.

```swift
let air = Blend.air
let ean32 = try Blend.enrichedAir(0.32)
```

## Find the Best Blend

The best blend for a depth is the enriched-air mix with the most oxygen that
stays within an oxygen partial pressure limit.
``GasCalculator/bestBlend(for:partialPressure:using:)`` finds it from the target
depth and the limit.

```swift
let configuration = Configuration(units: .metric, water: .salt)
let physicsCalculator = PhysicsCalculator(configuration: configuration)
let gasCalculator = GasCalculator(configuration: configuration)

let bestBlend = try gasCalculator.bestBlend(
    for: 33,
    partialPressure: 1.4,
    using: physicsCalculator)

let oxygen = try bestBlend.result.fractionalPressure(of: Oxygen())
print(oxygen.value) // 0.32
```

At 33 meters the absolute pressure is 4.3 atmospheres, so the exact fraction is
1.4 / 4.3, or about 0.326. The calculator rounds down to a whole percent, because
rounding up would exceed the limit.

The result is a validated blend, so it can go straight into other calculations.
Because of the rounding, its maximum operating depth is usually a little deeper
than the target depth.

```swift
let maximumOperatingDepth = try gasCalculator.maximumOperatingDepth(
    for: 1.4,
    in: bestBlend.result)
print(maximumOperatingDepth.result.value) // 33.75
```

At shallow depths the limit can be higher than the absolute pressure. No mix
reaches the limit there, so the result is pure oxygen. If an app only offers
certain mixes, compare the oxygen fraction with the richest one before
presenting the result.

## Topics

### Blend Types

- ``/DiveKitCore/Blend``
- ``/DiveKitCore/BlendState``
- ``/DiveKitCore/Blended``
- ``/DiveKitCore/Unblended``

### Gas Types

- ``/DiveKitCore/GasRepresentable``
- ``/DiveKitCore/Oxygen``
- ``/DiveKitCore/Nitrogen``
- ``/DiveKitCore/NarcoticPotency``

### Fractional Pressure

- ``/DiveKitCore/FractionalPressure``
- ``/DiveKitCore/PartialPressure``
