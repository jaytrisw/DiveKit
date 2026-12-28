# Errors

Handle recoverable validation and calculation failures with `DiveKit.Error`.

## Overview

DiveKit throwing APIs use typed throws and throw `DiveKit.Error`. Each error includes a `CallSite` so diagnostics can identify where the failure originated.

```swift
func printGaugePressure(at depth: Depth, configuration: Configuration) {
    let physicsCalculator = PhysicsCalculator(configuration: configuration)

    do {
        let gaugePressure = try physicsCalculator.gaugePressure(at: depth)
        print(gaugePressure.result.value)
    } catch {
        print(error.localizedDescription)
    }
}
```

## Error Categories

`DiveKit.Error` groups failures by domain:

- `negative` for values that must not be negative.
- `range` for lower-bound or upper-bound violations.
- `blend` for gas blend validation failures.
- `tank` for tank size validation failures.
- `gas` for gases that are invalid for an operation, such as a metabolic gas in a tissue compartment, or a gas whose half-time a decompression table has no coefficients for.

Each case carries a payload that describes the failure, and the `CallSite`
where it occurred. Switch over the cases to respond to specific failures.

Later releases can add cases to `DiveKit.Error` and to its payloads, so a `switch` over either needs an `@unknown default` case. The compiler then warns when a new case is not handled. A plain `default` also works, without that warning.

```swift
func message(for error: DiveKit.Error) -> String {
    switch error {
        case .negative(.depth(let depth), _):
            "Depth \(depth.value) must not be negative."
        case .range(.lowerBound(let provided, let expected), _):
            "\(provided) is too low. The limit is \(expected)."
        case .blend(.totalPressure(let total, _), _):
            "The blend's fractions total \(total), not 1."
        case .negative(_, let callSite),
             .range(_, let callSite),
             .blend(_, let callSite),
             .tank(_, let callSite),
             .gas(_, let callSite):
            "\(error.localizedDescription) (\(callSite))"
        @unknown default:
            error.localizedDescription
    }
}
```

## Localized Descriptions

`DiveKit.Error` conforms to `LocalizedError` through DiveKit's localization
support, so `localizedDescription` returns a localized message for every case.

## Topics

### Error Types

- ``/DiveKitCore/Error``
- ``/DiveKitCore/CallSite``
