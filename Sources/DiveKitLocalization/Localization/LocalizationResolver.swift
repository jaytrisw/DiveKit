import Foundation

/// A value that resolves DiveKit localization keys.
///
/// A resolver receives the key as a `String.LocalizationValue` so catalog-backed
/// implementations can preserve Foundation localization metadata. The
/// `arguments` array contains the C format arguments of quantity strings, and
/// is empty for every other string. The `locale` controls catalog lookup and
/// argument formatting for resolvers that support locale-specific output.
///
/// Rate strings also contain a placeholder, `%@`, but are resolved without
/// arguments. Return them with the placeholder in place, and DiveKit inserts the
/// localized base unit or quantity.
///
/// A resolved quantity string must format its argument with `%.3f`. DiveKit
/// finds that number and replaces it with the value at the precision of the
/// format style. With any other number format, the precision may be ignored.
///
/// The argument is already rounded to the precision the string is displayed
/// with, so that a plural variant can match the displayed number: 1.04 with no
/// decimals arrives as 1. Use it only to choose the variant and to format the
/// string, not to calculate another value, such as the depth in another unit.
///
/// - Since: 1.0.0
public struct LocalizationResolver: Sendable {
    /// Resolves a localization key, optional format arguments, and locale.
    ///
    /// - Since: 1.0.0
    public let resolve: Resolve

    /// Creates a locale-aware localization resolver.
    ///
    /// Foundation uses the locale in the example only to format arguments, so
    /// that resolver always looks up the app's language. A resolver from
    /// ``LocalizationResolver/catalog(named:in:)`` also follows the locale's
    /// language.
    ///
    /// - Parameter resolve: The closure used to resolve localization keys.
    ///
    /// ```swift
    /// let resolver = LocalizationResolver { key, arguments, locale in
    ///     let string = String(localized: key, table: "DiveKit", locale: locale)
    ///     return arguments.isEmpty
    ///         ? string
    ///         : String(format: string, locale: locale, arguments: arguments)
    /// }
    /// ```
    ///
    /// - Since: 1.0.0
    public init(resolve: @escaping Resolve) {
        self.resolve = resolve
    }

    /// A closure that resolves a localization key, optional format arguments,
    /// and locale.
    ///
    /// - Since: 1.0.0
    public typealias Resolve = @Sendable (String.LocalizationValue, [CVarArg], Locale) -> String
}
