# Experimental APIs

Opt in to decompression, trimix, narcotic-depth, and oxygen-exposure calculations that have not been validated.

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

A schedule first tries a direct ascent to the surface at the high gradient factor. If the tissues do not tolerate that, the ascent goes to the shallowest stop they tolerate at the low gradient factor. Each stop then lasts the fewest whole minutes after which they tolerate the next one, with the gradient factor changing linearly from the low one at the first stop to the high one at the surface. Before the first stop, gas is switched at its exact switch depth; from the first stop on, it is switched only on arrival at a stop. A schedule whose stops would take more than 999 minutes is an error. Tissues are checked only before each ascent and at the end of each whole minute of a stop, so a ceiling that forms and clears in between, as can happen when gases load in opposite directions after a switch, is not detected.

The gradient factor method is Erik C. Baker's.

### Repeat Dives

A second dive starts with the inert gas left from the first. Load the first dive's ascent, then the surface interval as a segment at depth `0`, and use the result in place of `surfaceTissues()`. This continues the first example above:

```swift
let surfaced = try calculator.loaded(tissues, through: schedule.result.segments)
let rested = try calculator.loaded(surfaced, through: [
    try DiveSegment(start: Depth(0), end: Depth(0), duration: Minutes(60), blend: .air)
])
let repeatLimit = try calculator.noDecompressionLimit(
    of: rested,
    at: Depth(18),
    breathing: .air)
```

Leftover inert gas is the only thing that makes a repeat dive different. The model adds no margin for bubbles from the earlier dive, for several dives in one day, or for several days of diving.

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

### Oxygen Exposure

`GasCalculator.oxygenExposure(through:using:)` calculates the oxygen a diver takes on during one dive, from the same segments the decompression calculations use. The result holds two measures:

- the pulmonary dose, in oxygen toxicity units (OTU);
- the central nervous system (CNS) exposure, as a fraction of the exposure limit, where `1` is 100%.

```swift
let nitrox = try Blend.enrichedAir(0.32)
let exposure = try gasCalculator.oxygenExposure(through: [
    try DiveSegment(start: Depth(0), end: Depth(30), duration: Minutes(2), blend: nitrox),
    try DiveSegment(start: Depth(30), end: Depth(30), duration: Minutes(23), blend: nitrox),
    try DiveSegment(start: Depth(30), end: Depth(0), duration: Minutes(4), blend: nitrox)
])

print("\(exposure.result.toxicityUnits) OTU")
switch exposure.result.centralNervousSystem {
    case .fraction(let fraction):
        print("CNS: \(fraction * 100)%")
    case .undefined(let segment):
        print("No limit for the segment starting at \(segment.start.value) m")
}
```

The built-in model, `OxygenExposure.Model.baker`, uses the equations in Erik C. Baker's *Oxygen Toxicity Calculations* with the NOAA single-exposure limits for normal exposures, from Table 15-1 of the [*NOAA Diving Manual*](https://archive.org/details/noaadivingmanual00unit) (October 1991). Baker's printed CNS example comes to 27.5%, and DiveKit gives 27.8% for the same dive. The program in the paper mishandles segments that cross 0.5 atmospheres, and DiveKit follows the paper's equations instead.

The normal limits end at an oxygen pressure of 1.6 atmospheres, and the CNS exposure is `.undefined` above that. The same table has exceptional exposure limits up to 2.0 atmospheres, which the manual reserves for lifesaving operations, so the built-in model does not use them. Oxygen at 20 ft in salt water is 1.606, so that common stop is undefined, while oxygen at 6 m is exactly 1.6 and is covered. OTU is reported either way.

To use other equations or limits, pass a different `OxygenExposure.Model`. <doc:TrackOxygenExposure> shows how to replace one of its closures.

Oxygen exposure has its own limitations:

- It covers one dive. It does not include earlier dives, recovery at the surface, or daily limits.
- A model sees only oxygen pressure, time, and one running total for each measure. It cannot account for workload, immersion, or a longer exposure history.
- The built-in model keeps the 1991 limit of 180 minutes at 1.3 atmospheres. It does not include the longer limit [Hoyt et al.](https://doi.org/10.28920/dhm55.3.262-270) recommended in 2025: 240 minutes of working time, then 240 minutes of resting decompression.
- A CNS fraction below `1` does not mean an exposure is safe.

### Mocks

The `DiveKitMocks` product has mocks of the experimental APIs for use in tests: `DecompressionCalculatorMock`, `Tissue.Loading.Mock`, and `OxygenExposure.Model.Mock`. They need the same opt-in:

```swift
@_spi(Experimental) import DiveKit
@_spi(Experimental) import DiveKitMocks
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

### Oxygen Exposure

- <doc:TrackOxygenExposure>
- ``GasCalculator/oxygenExposure(through:using:)``
- ``/DiveKitCore/OxygenExposure``
- ``DiveKitCore/OxygenExposure/Model``
