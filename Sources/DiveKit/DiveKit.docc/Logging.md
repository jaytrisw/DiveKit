# Logging

See the inputs, the configuration, and the result of each calculation.

## Overview

DiveKit logs nothing by default. Once logging is enabled, each call to a calculator method logs one entry, whether it returns a result or throws an error. Logging never changes the result or the error.

Enable it at launch for the whole app. By default, entries go to OSLog with the subsystem `DiveKit` and the category `Calculations`:

```swift
Log.standard.set(.enabled)
```

To use an app's own subsystem, pass a `Logger` from the `os` module. More than one logger can be passed, and each receives every entry, in order:

```swift
import DiveKit
import os

let logger = Logger(subsystem: "com.example.app", category: "DiveKit")
Log.standard.set(.enabled(logger))
```

Pass `.disabled` to turn logging off again.

## Log One Operation

`withMode(_:operation:)` changes the mode for one operation and does not change the shared default:

```swift
let maximumDepth = try Log.standard.withMode(.enabled) {
    try calculator.maximumOperatingDepth(for: 1.4, in: .air)
}
```

The mode also applies to the child tasks and the `Task { }` that the operation starts. It does not reach work started with `Task.detached` or on a dispatch queue, which uses the shared default. A scope inside another scope replaces its mode and does not add loggers to it, so `.disabled` silences part of a logged operation.

## Read an Entry

A ``/DiveKitCore/Log/Entry`` has a level, the calculator method that was called, and a message:

| Outcome | Level | Message |
| --- | --- | --- |
| A result | `debug` | `metric, 10.0 meters per atm, 1.025 kilograms per liters: returned 4.0 atmospheres for [30.0]` |
| An error | `error` | `metric, 10.0 meters per atm, 1.025 kilograms per liters: threw negative depth -1.0 for [-1.0]` |

The message starts with the units and the water model. `BuhlmannCalculator` adds its settings after them. The inputs come last, in the order of the method's parameters. They have no unit, because values such as `Depth` do not have one, and are in the configured units.

Messages are in English, whatever the locale. Their text can change in any release, so do not parse it.

An app that validates a text field by calling a calculator logs an `error` entry for each invalid value.

### Methods That Take an Unblended Mix

`partialPressure(of:blending:at:)` and `equivalentAirDepth(for:with:)` accept a `Blend<Unblended>`, validate it, and call the method that takes a `Blend<Blended>`. With `GasCalculator`, a result is logged once, under the method that calculated it, such as `GasCalculator.partialPressure(of:in:at:)`.

A client's own `GasCalculating` type logs nothing itself, so on such a type these two methods log only a blend that is not valid. If the type passes the call on to a `GasCalculator`, that calculator logs its own entry.

### Gas Switches in a Schedule

A decompression schedule shows which gas is breathed on each segment, but not why another one is not. The entry of `BuhlmannCalculator.schedule(of:from:breathing:switchingTo:)` therefore lists every gas that was offered, in the order given, with its switch depth. For an ascent on air from 45 m with two gases:

```
returned switches [Nitrogen 0.5 Oxygen 0.5 at 22.0 undone, Nitrogen 0.0 Oxygen 1.0 at 6.0] and segments [45.0 to 24.0 in …
```

- `undone` means that the switch was tried before the first stop and taken back, because the tissues did not tolerate the next stop. The gas can still be breathed from a later stop.
- `unused` means that the gas is not breathed on any segment. A direct ascent switches no gas. In a schedule with stops, compare the switch depth with the starting depth, the last stop, and the other gases to see why.

Without gases to switch to, the entry has only the segments.

### What Is Not Logged

- The gas switches that a schedule had tried before it threw an error.
- Initializers that throw, such as `Blend.enrichedAir(_:)`, and the building blocks in `Tissue` and `Buhlmann`.
- What an `OxygenExposure.Model` contains. It holds only closures, so its entry says `model`.
- The tensions in a set of tissues. The entry has their number of compartments and their table.

## Find Entries in OSLog

OSLog does not store `debug` entries by default, so results appear only while the log is being watched. Errors are stored. To watch both on a Mac:

```sh
log stream --level debug --predicate 'subsystem == "DiveKit"'
```

OSLog cuts a line at about 1,024 bytes. The result comes before the inputs for that reason, but an entry with a long profile can lose some of its inputs, and one with a long decompression schedule can lose all of them. A schedule's gas switches come before its segments, so they are normally kept. Another logger receives the whole message.

> Important: OSLog entries show their values. Anyone who can read the device's log, or a sysdiagnose from it, can read the depths, times, and gases. To hide them, use a logger that marks the message as private.

```swift
struct PrivateLogger: Log.Logger {
    let logger = Logger(subsystem: "com.example.app", category: "DiveKit")

    func log(_ entry: Log.Entry) {
        logger.debug("\(entry.callSite.description, privacy: .public) \(entry.message, privacy: .private)")
    }
}
```

## Write a Logger

A logger is any `Sendable` type with a `log(_:)` method:

```swift
struct ConsoleLogger: Log.Logger {
    func log(_ entry: Log.Entry) {
        print(entry.level, entry.callSite, entry.message)
    }
}

Log.standard.set(.enabled(ConsoleLogger()))
```

DiveKit calls `log(_:)` synchronously, on the thread of the calculation, so a slow logger slows the calculation. Calculations can run on several threads at once.

Later releases can add levels, so a `switch` over an entry's level needs an `@unknown default` case.

A calculation made inside `log(_:)` is logged too, which calls `log(_:)` again. Make it in a disabled scope:

```swift
func log(_ entry: Log.Entry) {
    Log.standard.withMode(.disabled) {
        // Calculations here are not logged.
    }
}
```

To test a logger, create entries with `Log.Entry.mock(level:callSite:message:)` from the DiveKitMocks product.

## Topics

### Configuration

- ``/DiveKitCore/Log``
- ``/DiveKitCore/Log/Mode``

### Loggers

- ``/DiveKitCore/Log/Logger``
- ``/DiveKitCore/Log/Entry``
- ``/DiveKitCore/Log/Level``
