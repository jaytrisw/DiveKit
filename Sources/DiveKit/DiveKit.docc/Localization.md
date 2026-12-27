# Localization

Format DiveKit values with localized unit names, descriptions, and quantities.

## Overview

DiveKit provides localization protocols and format styles for decimal domain values. Use them to format values such as depth, mass, pressure, volume, and rates.

```swift
let depth = Depth(30)
let formattedDepth = depth.formatted(.depth(.meters, style: .short))
```

The unit labels the value and does not convert it. To show a value in another unit, convert it first, as described in <doc:Calculations#Convert-Units>.

Use a locale or precision when the caller needs a specific localization or
numeric presentation. Format-style locale controls string-catalog lookup,
plural selection, and numeric formatting for that formatting operation. When the
catalog has no translation of a string in the locale's language, that string
stays in the app's language. The unit name is singular or plural to match the
number as displayed, so 1.04 feet with no decimals is "1 foot".

```swift
let maximumDepth = Depth(33)
let formattedMaximumDepth = maximumDepth.formatted(
    .depth(.feet, style: .short)
        .precision(.fractionLength(1))
        .locale(Locale(identifier: "en_US")))
```

## Format Rates

Rates use the base unit they are measured per minute in.

```swift
let rate = Rate<Pressure>(18)
let formattedRate = rate.formatted(.rate(.perMinute(.bar), style: .short))
```

## Localize Units

Units provide localized titles, descriptions, and quantity strings.

```swift
let localizedTitle = Pressure.Unit.bar.localizedTitle
let localizedDescription = Pressure.Unit.bar.localizedDescription(for: .full)
```

## Use a Custom String Catalog

DiveKit resolves localized strings through `Localization.standard.resolver`.
Install a resolver during app startup when an app or package provides DiveKit
strings in a custom bundle or catalog. The bundle must expose the table through
Foundation localization lookup.

If the strings live in the app's default `Localizable` catalog, pass the app
bundle.

```swift
Localization.standard.set(.catalog(in: .main))
```

If the strings live in a separate catalog, pass its table name.

```swift
Localization.standard.set(
    .catalog(
        named: "DiveKit",
        in: .main))
```

If the catalog lives in a Swift package, pass that package's resource bundle.

```swift
Localization.standard.set(
    .catalog(
        named: "DiveKit",
        in: Bundle.module))
```

For custom lookup behavior, install a resolver closure directly. Foundation uses
the locale here only to format arguments, so this resolver always looks up the
app's language. `.catalog(named:in:)` also follows the locale's language.

```swift
Localization.standard.set { key, arguments, locale in
    let localized = String(
        localized: key,
        table: "DiveKit",
        bundle: .main,
        locale: locale)

    guard !arguments.isEmpty else {
        return localized
    }

    return String(format: localized, locale: locale, arguments: arguments)
}
```

All unit localization and formatting APIs use the active resolver.

```swift
let depth = Depth(33)
let formattedDepth = depth.formatted(.depth(.feet, style: .full))
```

Use `Localization.standard.set(_:)` to change the shared default locale for
localization and formatting calls, or `withLocale(_:operation:)` to scope a
locale to a single task hierarchy. Format styles with an explicit locale keep
using that locale.

```swift
Localization.standard.withLocale(Locale(identifier: "en_US")) {
    let localizedTitle = Depth.Unit.feet.localizedTitle
}
```

### Keep the Number Format

Quantity strings, such as `%.3f ft`, must keep `%.3f` exactly. DiveKit finds the number it produces and replaces it with the value at the requested precision, so with another format, such as `%.1f`, that precision may be ignored. To change how many decimals an app shows, leave the string alone and use `.precision(_:)` on the format style.

```swift
let roundedDepth = Depth(33.25).formatted(
    .depth(.feet, style: .short)
        .precision(.fractionLength(1)))
```

## Copy DiveKit's Strings into an App Catalog

DiveKit includes the `catalog-sync` command plugin, which copies DiveKit's string catalog keys into a host app's catalog so the app can override or translate them. After syncing into the app's default catalog, install `.catalog(in: .main)` as shown above.

```sh
swift package plugin \
  --package divekit \
  --allow-writing-to-package-directory \
  catalog-sync \
  --target Sources/App/Resources/Localizable.xcstrings
```

Add `--dry-run` to preview the changes without writing. In Xcode, run the plugin from the host project or target and pass the catalog path as its argument.

The sync only adds missing keys. When the target catalog doesn't exist, the plugin copies DiveKit's catalog to that path. After that, existing keys are never changed, so the app's overrides and translations survive, but a DiveKit release that changes a default string, adds plural variants, or adds a localization to an existing key is not picked up. Review those keys by hand when updating DiveKit. The README covers projects without a `Package.swift` and catalogs outside the package directory.

For a step-by-step example, see <doc:LocalizeADiveApp>.

## Topics

### Localization Types

- ``/DiveKitLocalization/Localization``
- ``/DiveKitLocalization/LocalizationResolver``
- ``/DiveKitLocalization/LocalizationStyle``
- ``/DiveKitLocalization/LocalizationComponent``
- ``/DiveKitLocalization/LocalizationProviding``
- ``/DiveKitLocalization/LocalizedTitleProviding``
- ``/DiveKitLocalization/LocalizedDescriptionProviding``

### Formatting

- ``/DiveKitLocalization/DecimalUnitLocalizable``
- ``/DiveKitLocalization/DecimalUnitFormatStyle``
- ``/DiveKitLocalization/DecimalUnitLocalizable/formatted(_:)``
