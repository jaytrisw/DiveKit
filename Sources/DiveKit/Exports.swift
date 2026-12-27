// Lets clients use DiveKit types in public API with only `import DiveKit`.
//
// CoreAliases.swift and LocalizationAliases.swift give clients the names. Swift
// also requires public API to import the modules that declare those types and
// their conformances, which clients can't do, so DiveKit re-exports them.
//
// Re-exporting one declaration is enough for its whole module, and exposes no
// other names. Do not re-export all of DiveKitCore: its experimental types are
// plain `public`, so clients would see them without
// `@_spi(Experimental) import DiveKit`.
@_exported import protocol DiveKitCore.ResultRepresentable
@_exported import protocol DiveKitLocalization.TitleLocalizationComponent

// All of its types are `package`, so this exposes only conformances, such as
// `Depth: Comparable`.
@_exported import DiveKitInternal
