import Foundation

public extension LocalizationResolver {
    /// The default DiveKit localization resolver.
    ///
    /// This resolver reads DiveKit's packaged localization resources using the
    /// active locale.
    ///
    /// - Since: 1.0.0
    static let `default`: Self = .catalog(in: .module)

    /// Creates a resolver that reads a string catalog from a bundle.
    ///
    /// The resolver uses the locale passed to ``LocalizationResolver/resolve``
    /// to choose the catalog's language and to format arguments. When the
    /// catalog has no translation of a key in the locale's language, or the
    /// locale is `Locale.autoupdatingCurrent`, the resolver uses the app's
    /// language.
    ///
    /// - Parameters:
    ///   - table: The string catalog table name. Defaults to `Localizable`.
    ///   - bundle: The bundle that contains the string catalog.
    /// - Returns: A resolver backed by the specified catalog.
    /// - Since: 1.0.0
    static func catalog(
        named table: String = "Localizable",
        in bundle: Bundle) -> Self {
            .init { key, arguments, locale in
                bundle.string(for: key, table: table, locale: locale)
                    .applying(arguments, locale: locale)
            }
        }
}

private extension Bundle {
    /// Returns a key's string in a locale's language, or in the app's language
    /// when it has no translation.
    ///
    /// - Parameters:
    ///   - key: The key to look up.
    ///   - table: The string catalog table name.
    ///   - locale: The locale whose language to look for.
    /// - Returns: The localized string, or the key if neither language has it.
    /// - Since: 1.0.0
    func string(for key: String.LocalizationValue, table: String, locale: Locale) -> String {
        let localizedBundle = localized(for: locale)
        let string = String(localized: key, table: table, bundle: localizedBundle, locale: locale)

        // A missing translation resolves to the key. `LocalizationValue` doesn't
        // expose its key, but looking it up in a table that doesn't exist does.
        guard localizedBundle != self,
              string == String(localized: key, table: "\(table).missing", bundle: localizedBundle, locale: locale) else {
            return string
        }

        return String(localized: key, table: table, bundle: self, locale: locale)
    }

    /// Returns the bundle of the localization that matches a locale's language.
    ///
    /// `String(localized:table:bundle:locale:)` uses its locale only to format
    /// arguments. The language comes from the bundle, so choosing another one
    /// takes the bundle of that localization.
    ///
    /// - Parameter locale: The locale whose language to look for.
    /// - Returns: The localization's bundle, or this bundle when none matches or
    ///   the locale is `Locale.autoupdatingCurrent`.
    /// - Since: 1.0.0
    func localized(for locale: Locale) -> Bundle {
        // `preferredLocalizations` returns a fallback when nothing matches, so
        // compare languages to tell the two apart.
        guard locale != .autoupdatingCurrent,
              let localization = Bundle.preferredLocalizations(
                from: localizations,
                forPreferences: [locale.identifier(.bcp47)]).first,
              Locale.Language(identifier: localization).languageCode == locale.language.languageCode,
              let path = path(forResource: localization, ofType: "lproj") else {
            return self
        }

        return Bundle(path: path) ?? self
    }
}

private extension String {
    func applying(_ arguments: [CVarArg], locale: Locale) -> String {
        guard !arguments.isEmpty else {
            return self
        }

        return .init(format: self, locale: locale, arguments: arguments)
    }
}
