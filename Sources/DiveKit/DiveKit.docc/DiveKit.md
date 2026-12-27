# ``DiveKit``

Build diving calculations with typed values, validated gas blends, localized units, and domain-specific errors.

## Overview

DiveKit provides calculators and model types for common recreational diving
calculations: pressure and gas volume, partial pressure, blend planning, gas
consumption, and buoyancy. Inputs are typed values, and throwing APIs report
invalid input with `DiveKit.Error`.

```swift
import DiveKit

let configuration = Configuration(units: .metric, water: .salt)
let physicsCalculator = PhysicsCalculator(configuration: configuration)

let absolutePressure = try physicsCalculator.atmospheresAbsolute(at: 30)
```

Start with <doc:GettingStarted> to add the package and run a first
calculation.

### Limitations

DiveKit's calculations have not been validated for planning real dives. Do not use them as a substitute for a dive computer, published tables, or training.

- **Sea level only.** Surface pressure is fixed at one atmosphere. DiveKit does not model altitude, so do not rely on any result that depends on ambient pressure at altitude.
- **Ideal gas.** Respiratory minute volume treats gas as ideal, with no compressibility factor, which overstates the gas in a high-pressure cylinder by several percent.
- **Unit conventions.** Metric salt water uses 10 m and imperial salt water 33 ft per atmosphere. Metric fresh water uses 10.3 m and imperial fresh water 34 ft. In both, the two unit systems differ by about 0.6%, so the same dive gives slightly different results in each unit system.

## Topics

### Tutorials

- <doc:PlanANitroxDive>
- <doc:ConvertBetweenUnits>
- <doc:TrackOxygenExposure>
- <doc:LocalizeADiveApp>
- <doc:TestWithMocks>

### Articles

- <doc:GettingStarted>
- <doc:Calculations>
- <doc:GasBlends>
- <doc:Localization>
- <doc:Errors>
- <doc:Logging>
- <doc:ExperimentalAPIs>

### Calculators

- ``PhysicsCalculator``
- ``GasCalculator``
- ``BuoyancyCalculator``

### Essentials

- ``/DiveKitCore/Configuration``
- ``/DiveKitCore/Units``
- ``/DiveKitCore/Water``

### Calculations

- ``/DiveKitCore/Calculation``
- ``/DiveKitCore/PhysicsCalculating``
- ``/DiveKitCore/GasCalculating``
- ``/DiveKitCore/BuoyancyCalculating``

### Domain Values

- ``/DiveKitCore/Depth``
- ``/DiveKitCore/Mass``
- ``/DiveKitCore/Minutes``
- ``/DiveKitCore/Pressure``
- ``/DiveKitCore/Volume``
- ``/DiveKitCore/Rate``
- ``/DiveKitCore/PartialPressure``
- ``/DiveKitCore/FractionalPressure``
- ``/DiveKitCore/Buoyancy``
- ``/DiveKitCore/Object``
- ``/DiveKitCore/Tank``

### Gas Blends

- ``/DiveKitCore/Blend``
- ``/DiveKitCore/BlendState``
- ``/DiveKitCore/Blended``
- ``/DiveKitCore/Unblended``
- ``/DiveKitCore/GasRepresentable``
- ``/DiveKitCore/Oxygen``
- ``/DiveKitCore/Nitrogen``
- ``/DiveKitCore/NarcoticPotency``

### Localization

- ``/DiveKitLocalization/LocalizationStyle``
- ``/DiveKitLocalization/LocalizationComponent``
- ``/DiveKitLocalization/LocalizationProviding``
- ``/DiveKitLocalization/DecimalUnitLocalizable``
- ``/DiveKitLocalization/DecimalUnitFormatStyle``

### Errors

- ``/DiveKitCore/Error``
- ``/DiveKitCore/CallSite``

### Logging

- ``/DiveKitCore/Log``
