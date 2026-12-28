# ``DiveKitMocks``

Test code that uses DiveKit by choosing what its calculators return and checking how they were called.

## Overview

DiveKitMocks has a mock for each of DiveKit's calculator protocols and for each of the models that DiveKit takes as a value. Every mock records its calls, so a test can check the input, the output, and the number of calls.

Add the `DiveKitMocks` product to a test target only:

```swift
.testTarget(
    name: "AppTests",
    dependencies: [
        "App",
        .product(name: "DiveKitMocks", package: "DiveKit")
    ])
```

Failures are reported to Swift Testing and to XCTest.

<doc:/tutorials/DiveKit/TestWithMocks> tests a small dive planner step by step.

### Choose What a Mock Returns

Code that takes a protocol, such as `any GasCalculating`, can be given a mock. Use ``given(_:)`` to choose the result of a call, and ``Mock/Parameter`` to choose which calls it applies to:

```swift
import DiveKit
import DiveKitMocks

let mock = GasCalculatorMock(.metric, water: .salt)

given(mock)
    .maximumOperatingDepth(for: .value(1.4), in: .any)
    .willReturn(.mock(12, unit: .meters, configuration: mock.configuration))
    .bestBlend(for: .any, partialPressure: .any)
    .willThrow(.negative(.depth(-1), .mock()))
```

When several results match a call, they are used in the order they were given. The last one is kept and returned by every later call.

### Verify Calls

Use ``verify(_:)`` to check the number of calls:

```swift
verify(mock)
    .maximumOperatingDepth(for: .value(1.4), in: .any).called(.once)
    .bestBlend(for: .any, partialPressure: .any).called(.never)
```

To check more than the number, read the recorded calls. Each ``Mock/Call`` has the arguments and the result:

```swift
let call = try #require(verify(mock).maximumOperatingDepth(for: .any, in: .any).calls.first)

#expect(call.input.partialPressure == 1.4)
#expect(try call.output.get().result.value == 12)
```

### Calls With No Given Result

A call that matches no given result fails the test. It still returns what the real calculator does, so the rest of the test runs. To allow such calls, for example to check only how a calculator is used, create the mock with ``Mock/Unstubbed/calculates``:

```swift
let mock = GasCalculatorMock(
    configuration: Configuration(units: .metric, water: .salt),
    unstubbed: .calculates)
```

### Mock a Model

DiveKit takes some behavior as a value that holds closures, such as `LocalizationResolver`. The mock of such a type is nested in it, and has a property with the value to pass on:

```swift
let mock = LocalizationResolver.Mock()

given(mock).resolve().willReturn("30.000 fathoms")

let string = Localization.standard.withResolver(mock.resolver) {
    Depth(30).formatted(.depth(.feet, style: .short))
}

verify(mock).resolve(arguments: .value([30])).called(.once)
```

### Test a Logger

DiveKit creates the entries that a `Log.Logger` receives. Use `Log.Entry.mock(level:callSite:message:)` to create one in a test:

```swift
logger.log(.mock(level: .error, message: "threw negative depth -1.0"))
```

### Mock an Experimental API

The mocks of DiveKit's experimental APIs need the same opt-in as the APIs themselves:

```swift
@_spi(Experimental) import DiveKit
@_spi(Experimental) import DiveKitMocks

let mock = OxygenExposure.Model.Mock()

given(mock)
    .toxicityUnits(duration: .value(20)).willReturn(7)
    .centralNervousSystem().willReturn(0.1)

let profile = [try DiveSegment(start: 30, end: 30, duration: 20, blend: .air)]
let exposure = try GasCalculator(.metric, water: .salt)
    .oxygenExposure(through: profile, using: mock.model)
```

## Topics

### Calculators

- ``PhysicsCalculatorMock``
- ``GasCalculatorMock``
- ``BuoyancyCalculatorMock``
- ``DecompressionCalculatorMock``

### Models

- ``DiveKitLocalization/LocalizationResolver/Mock``
- ``DiveKit/Tissue/Loading/Mock``
- ``DiveKitCore/OxygenExposure/Model/Mock``

### Stubs and Verification

- ``given(_:)``
- ``verify(_:)``
- ``Mocking``
- ``Mock``
