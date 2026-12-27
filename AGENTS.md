# Agent Instructions

DiveKit is a Swift package of dive-planning calculations: gas blends, partial pressures, buoyancy,
tank math, and an experimental decompression model. It targets Swift 6.2, macOS 13, and iOS 16.

## Working With the User

- Discuss before building. Questions such as "can we do X?" or "X should be part of it" open a
  design conversation; they are not a go-ahead. Propose, list open questions, and wait for an
  explicit "implement it" before editing files, creating branches or worktrees, or changing Git
  state.
- The user owns Git. Never commit, and never ask or offer to commit. Leave changes uncommitted and
  report what changed.
- Keep PR descriptions and commit bodies brief: a one-line summary and a few short bullets. Lead
  with why the change exists.

## Versioning

- DiveKit 1.0.0 is an unreleased beta. Take the version from `version.json`, never from commit
  messages or tags.
- New public API doc comments use `- Since: 1.0.0`. Never invent a later version.
- Breaking changes are fine during the beta. Do not treat them as blockers in reviews or call them
  out as "breaking" in PR descriptions.

## Package Layout

| Target | Role |
| --- | --- |
| `DiveKitCore` | Value types, protocols, units, and `Error`. |
| `DiveKitInternal` | Package-only helpers: `Validator`, `Mappable`, `DecimalRepresentable`. |
| `DiveKitLocalization` | Localization keys, format styles, and `Localizable.xcstrings`. |
| `DiveKit` | The main public product: calculators, convenience initializers, and re-exports through `CoreAliases.swift` and `LocalizationAliases.swift`. |
| `DiveKitMocks` | A separate public product for test targets: calculator mocks such as `GasCalculatorMock`, and protocol witness mocks nested in their type, such as `Tissue.Loading.Mock`. |
| `DiveKitCatalogSyncCore`, `catalog-sync`, `DiveKitCatalogSyncPlugin` | The string catalog sync tool and command plugin. |
| `DiveKitTestSupport` | Helpers and tags shared by the test targets, in `Tests/DiveKitTestSupport`. |

When a `DiveKitCore` type becomes public, add a `@_documentation(visibility: private)` typealias
for it in `Sources/DiveKit/CoreAliases.swift`. Do the same for a `DiveKitLocalization` type in
`Sources/DiveKit/LocalizationAliases.swift`.

## API Design

- Public APIs take inputs as data. Never design an API where the library calls back into a
  caller-supplied closure to fetch inputs. When a design needs per-item values, take a data
  structure (a parameter pack, as in `Blend.init` and `Tissue.Compartment.init`, or a list) and
  report outcomes in the return value, for example an enum with `.tracked` and `.untracked` cases.
- Closures are acceptable only as deliberate flexibility points that most consumers never
  construct: protocol witnesses such as `Tissue.Loading` (which ships `.schreiner` and `.haldane`),
  `Water` (which ships `.salt` and `.fresh`, whose values differ by unit system), and the
  package-only `Validator`.
- New, unsettled API ships under `@_spi(Experimental)`: mark its declarations in `DiveKit` and its
  typealiases in `CoreAliases.swift`. New `DiveKitCore` declarations behind them, including `Error`
  payload cases, stay plain `public`, because clients cannot SPI-import `DiveKitCore` and so could
  not name them.
- Throwing APIs use typed throws, `throws(Error)`, and attach a `CallSite`.
- Every public calculator method logs one entry for each call. Put its body in
  `Log.standard.calculation` and pass the inputs in the order of the parameters. A method that only
  validates its input and forwards to another calculator method uses `Log.standard.failure` for the
  validation. Give a new input or result type a `LogDescribable` conformance, and add both a success
  and a failure to `LoggedCall` in the tests.
- Validate finiteness before sign or range. Reuse the validators in
  `Sources/DiveKitInternal/Validator` instead of writing ad hoc checks.

## Documentation

- Every public declaration has a doc comment ending in `- Since: 1.0.0`. Include `- Parameters:`,
  `- Returns:`, and `- Throws:` where they apply, and a short `swift` example for initializers and
  entry points. An initializer needs no example if it takes no arguments, only wraps a number, as
  in `Depth(30)`, or is called through a literal. Neither does a mock's initializer if the mock's
  own documentation shows one.
- State units in prose (atmospheres, minutes) and say what a type does not do when the boundary
  matters for safety.
- Cite the source of physical constants and coefficients, such as Bennett and Rostain (2003).
- Write in American English, in an impersonal third-person voice: no "you" or "your". Use the
  serial comma and straight apostrophes. Wrap doc comments near 80 columns; do not hard-wrap
  paragraphs in the DocC articles.
- Start function and initializer summaries with a third-person verb ("Returns", "Creates",
  "Calculates"). Types, properties, and cases use a noun phrase or a statement; conformance
  extensions use "Allows X to be …". Give `- Throws:` one clause per error, opening with the error.
- Update the DocC articles in `Sources/DiveKit/DiveKit.docc` when a change affects them, for
  example `Errors.md` when an error category or its description changes.
- Update `ExperimentalAPIs.md` when `@_spi(Experimental)` API is added, removed, or promoted to
  regular public API.

## Adding an Error

A new payload case, such as `Error.Gas.unmodeled`, touches all of these:

1. The payload enum in `Sources/DiveKitCore/Error/` (`Input+Gas.swift` and its siblings), including
   its `Equatable` conformance.
2. `Sources/DiveKitLocalization/Internal/Localization/LocalizedKey.swift`, with a key in the form
   `dive.kit.error.<domain>.<case>`.
3. `Sources/DiveKitLocalization/Internal/Localization/Error+LocalizationKey.swift`.
4. `Sources/DiveKitLocalization/Resources/Localizable.xcstrings`, with a `comment` that tells
   translators when the text appears and what its diving terms and placeholders mean. On macOS,
   `LocalizationCatalogSourceTests` fails if a key from step 2 is missing here or has no comment.
5. `Sources/DiveKitInternal/Log/Error+LogDescribable.swift`, with the text for log messages, and its
   expected text in `LogDescriptionTests`.
6. `Sources/DiveKit/DiveKit.docc/Errors.md`, when the category's description no longer covers it.

A new category also needs a case in `Sources/DiveKitCore/Error/Error.swift`, a branch in
`Error.localizationValue` (in the step 3 file), and an entry in the `Errors.md` category list. Mark
its payload enum `@nonexhaustive`, as the others are, so that a later case does not break clients.

## Swift Style

SwiftLint runs in strict mode. The build-tool plugin is only on the test targets. Do not add it to
any other target: every app that builds DiveKit would then run it too. Check the library and the
catalog sync tool with the `swiftlint` command under Validation. Fix warnings; do not disable rules
inline.

This project uses a custom wrapping style that `swift-format` cannot express. Do not run
`swift format` unless the user asks for its output.

For multi-line declarations and calls, keep the closing parenthesis on the final parameter or
argument line, never on its own line. Indent the body one level past the parameters.

```swift
public init(
    depth: Double,
    surfaceVolume: Double) {
        self.depth = depth
        self.surfaceVolume = surfaceVolume
    }
```

```swift
let compartment = Tissue.Compartment(
    try .init(of: .nitrogen, halfTime: .init(5), tension: .init(0.74)),
    try .init(of: .helium, halfTime: .init(1.88), tension: .init(0)))
```

Multi-line closure types follow the same rule:

```swift
public var load: @Sendable (
    _ tension: Double,
    _ inspired: (from: Double, to: Double),
    _ halfTime: Double,
    _ duration: Double) -> Double
```

For calls with a trailing closure, attach the closing parenthesis to the final argument line before
the closure:

```swift
try expectThrowsError(
    when: try Tissue.Compartment.Component(of: input.gas, halfTime: .init(10), tension: .init(0.2)),
    then: input.expectedError) { error in
        #expect(error.localizationValue == "dive.kit.error.gas.metabolic")
    }
```

Write calculations as one chain of operators, not step-by-step locals. Validate the input, pair
values with `with`, transform them with `map`, and end with the result:

```swift
let callSite: CallSite = .from(self)
return try volume
    .validatedFiniteNonNegative(callSite)
    .with { () throws(DiveKit.Error) in
        try configuration.atmospheresAbsolute(at: depth, callSite)
    }
    .map { $0.first.value / $0.second.result.value }
    .map { .decimal($0, unit: \.volume, from: configuration) }
```

- Declare values that the whole chain captures, such as `callSite` and `increase`, before it.
- Build collections with `map`, `sorted`, `reduce`, or `Dictionary(_:uniquingKeysWith:)`, not a
  `var` and a `for` loop. Use `accumulate` instead of `reduce` when the closure throws, because it
  keeps the typed error.
- Use locals or loops where they read better: numeric formulas whose steps need names, state
  machines such as `Buhlmann.Ascent`, and chains that would nest tuples, like `$0.first.second`.

Other conventions:

- Name files `Type.swift`, `Type+Feature.swift`, or `Outer.Inner.swift` for nested types.
- Nest related types under a namespace enum, such as `Tissue` and `Buhlmann`.
- Decimal literals are `Double`. Do not round-trip through `Float`.

## Testing

Tests use Swift Testing, not XCTest.

- One suite per file in `Tests/DiveKitTests/TestCases`, or in `Tests/DiveKitMocksTests` for the
  mocks, named `<Subject>Tests`, with a readable `@Suite` name and tags from
  `Tests/DiveKitTestSupport/Tags.swift`. Add a tag there when a new area needs one.
- Structure tests with the `given { } when: { } then: { }` helpers in
  `Tests/DiveKitTestSupport/ExpectCalculation.swift`, not with comments.
- Assert errors with `expectThrowsError`, checking both the `Error` value (including its call site)
  and its `localizationValue`. For NaN inputs, use `expectThrowsNaNUpperBound`, because NaN payloads
  never compare equal.
- Compare floating-point results with `isApproximately`.
- Expected values for physics and decompression math must be traceable to a published source or an
  independent calculation, with the source and tolerance stated in the test.
- Import experimental API with `@_spi(Experimental) @testable import DiveKit`. Omit `@testable` in
  tests of the public interface, such as `BuhlmannCalculatorPublicInterfaceTests`, so they compile
  only against what clients can name.
- Import shared helpers with `import DiveKitTestSupport`, adding `@_spi(Experimental)` for helpers
  that use experimental API. Put helpers that several test targets need in that target.

## Validation

Run the narrowest relevant check for what changed, and report each command and its result.

```sh
swift build
swift test --filter <SuiteName>
swift test --filter DiveKitCatalogSyncTests
Scripts/check-tutorials.sh
swift package plugin --allow-writing-to-package-directory swiftlint --strict
```

Run `Scripts/check-tutorials.sh` when public API or a tutorial changes. It compiles and runs the code
in the DocC tutorials, which `swift build` does not check.

CI runs SwiftLint, `swift build`, the tutorial check, and the catalog sync tests above, then the
`DiveKit` test plan on macOS and on an iPhone simulator:

```sh
xcodebuild test -skipPackagePluginValidation -scheme DiveKit -destination 'platform=macOS' -testPlan DiveKit
xcodebuild test -skipPackagePluginValidation -scheme DiveKit -destination 'platform=iOS Simulator,name=<iPhone>' -testPlan DiveKit
```

Replace `<iPhone>` with a device from `xcrun simctl list devices available`.

## Repository

- `develop` is the integration branch and PR target. Releases merge into `main` from branches named
  exactly `release-X.Y.Z`.
- Plans live in `.plan/` (ignored by Git). When a plan exists for the work, its "Constraints
  Already Decided" and "Decisions" sections are requirements.
- Review output goes to `.reviews/` and audit output to `.audits/` (both ignored by Git). Older
  reviews are in `review/`.
- `docs/` is DocC output that the documentation workflow regenerates. Do not edit it by hand.
- CI reads the runner label from `.runner` and the Xcode version from `.xcode-version`.
