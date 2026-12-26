# Experimental APIs

Opt in to decompression, trimix, and narcotic-depth calculations that have not been validated.

## Overview

Some DiveKit APIs are marked `@_spi(Experimental)`. They are public, ship in releases, and are documented here, but a client must opt in to use them:

```swift
@_spi(Experimental) import DiveKit
```

> Warning: These calculations have not been validated for planning real dives. Do not use them as a substitute for a dive computer, published tables, or training.

They stay experimental until they have been validated. Each symbol's own documentation, listed below and available in Xcode's Quick Help after opting in, describes its inputs, errors, and limitations. Symbols declared in DiveKit carry an SPI badge.

## What Is Experimental

### Decompression

`BuhlmannCalculator` implements the Bühlmann ZH-L16C model with gradient factors. It tracks inert gas in a diver's tissues and calculates:

- the ceiling, the shallowest depth the tissues tolerate;
- the no-decompression limit at a depth;
- an ascent schedule with decompression stops and gas switches.

```swift
@_spi(Experimental) import DiveKit

let configuration = Configuration(units: .metric, water: .salt)
let calculator = BuhlmannCalculator(configuration: configuration)
let tissues = try calculator.loaded(
    try calculator.surfaceTissues(),
    through: [
        try DiveSegment(start: Depth(0), end: Depth(40), duration: Minutes(2), blend: .air),
        try DiveSegment(start: Depth(40), end: Depth(40), duration: Minutes(25), blend: .air)
    ])
let schedule = try calculator.schedule(
    of: tissues,
    from: Depth(40),
    breathing: .air,
    switchingTo: [try .enrichedAir(0.5)])
```

Change the gradient factors, ascent rate, and stop depths through `BuhlmannCalculator.Settings`:

```swift
var settings = BuhlmannCalculator.Settings.defaults(for: .metric)
settings.gradientFactors = try GradientFactors(
    low: try GradientFactor(0.3),
    high: try GradientFactor(0.85))
settings.ascent = try AscentProfile(
    rate: Rate<Depth>(9),
    stopInterval: Depth(3),
    lastStop: Depth(3))
let customCalculator = BuhlmannCalculator(configuration: configuration, settings: settings)
```

The calculator is built on lower-level building blocks that are also available: `Tissue` for compartment loading with the Schreiner and Haldane equations, and `Buhlmann.Table` for coefficient tables, ceilings, no-decompression limits, and schedules on compartments loaded by hand.

Schedules are checked against decotengu, an independent ZH-L16-GF planner.

### Helium and Trimix

`Helium` is available as a gas, and `Blend.trimix(oxygen:helium:)` builds a validated oxygen, helium, and nitrogen mix.

```swift
let trimix = try Blend.trimix(oxygen: 0.18, helium: 0.45)
```

### Equivalent Narcotic Depth

`GasCalculator.equivalentNarcoticDepth(for:with:treating:)` calculates END from each gas's narcotic potency. Oxygen is not narcotic by default; pass `.narcotic(.oxygen)` to treat it as narcotic, as many agencies do.

```swift
let gasCalculator = GasCalculator(configuration: configuration)
let end = try gasCalculator.equivalentNarcoticDepth(
    for: 60,
    with: trimix,
    treating: .narcotic(.oxygen))
```

## Limitations

The limitations in <doc:DiveKit> apply here too. In particular, surface pressure is fixed at one atmosphere, so at altitude no-decompression limits are too long and ceilings too shallow.

## Topics

### Decompression

- ``BuhlmannCalculator``
- ``/DiveKitCore/DecompressionCalculating``
- ``/DiveKitCore/DiveSegment``
- ``/DiveKitCore/DecompressionSchedule``
- ``/DiveKitCore/NoDecompressionLimit``
- ``/DiveKitCore/GradientFactors``
- ``/DiveKitCore/GradientFactor``
- ``/DiveKitCore/AscentProfile``

### Decompression Building Blocks

- ``Tissue``
- ``Buhlmann``

### Helium and Trimix

- ``/DiveKitCore/Helium``
- ``DiveKitCore/GasRepresentable/helium``
- ``DiveKitCore/Blend/trimix(oxygen:helium:)``

### Equivalent Narcotic Depth

- ``GasCalculator/equivalentNarcoticDepth(for:with:treating:)-(_,Blend<Blended>,_)``
- ``GasCalculator/equivalentNarcoticDepth(for:with:treating:)-(_,Blend<Unblended>,_)``
- ``NarcoticTreatment``
