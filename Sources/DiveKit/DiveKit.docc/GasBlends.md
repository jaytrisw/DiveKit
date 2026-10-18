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
