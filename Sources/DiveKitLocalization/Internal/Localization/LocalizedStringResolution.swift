import Foundation

/// Looks up a localized string with the active resolver.
///
/// - Parameter key: The localization key to resolve.
/// - Returns: The localized string for `key`.
/// - Since: 1.0.0
package func localizedString(for key: String.LocalizationValue) -> String {
    Localization.standard.resolver.resolve(key, [], Localization.standard.locale)
}

/// Looks up and formats a localized quantity string.
///
/// - Parameters:
///   - key: The localization key to resolve.
///   - quantity: The quantity used for localized string formatting.
/// - Returns: The localized string with `quantity` applied.
/// - Since: 1.0.0
package func localizedString(
    for key: String.LocalizationValue,
    quantity: Double) -> String {
    localizedString(
        for: key,
        quantity: quantity,
        locale: Localization.standard.locale,
        precision: .none)
}

/// Looks up and formats a localized quantity string.
///
/// The plural variant matches the number as displayed, so 1.04 with no decimals
/// is "1 foot". Inside a format style, that is the number at the style's
/// precision.
///
/// - Parameters:
///   - key: The localization key to resolve.
///   - quantity: The quantity to format.
///   - locale: The locale used to localize the string and format the numeric value.
///   - precision: The precision used to format the numeric value.
/// - Returns: The localized string with `quantity` applied.
/// - Since: 1.0.0
package func localizedString(
    for key: String.LocalizationValue,
    quantity: Double,
    locale: Locale,
    precision: NumberFormatStyleConfiguration.Precision?) -> String {
    let displayedQuantity = quantity.rounded(toDisplayed: Localization.formatStylePrecision ?? precision)
    let localizedQuantity = Localization.standard.resolver.resolve(key, [displayedQuantity], locale)

    return localizedQuantityString(
        localizedQuantity,
        quantity: quantity,
        locale: locale,
        precision: precision,
        replacing: displayedQuantity.formattedForStringCatalog(locale: locale))
}

/// Replaces the default formatted number in a localized quantity string.
///
/// - Parameters:
///   - localizedQuantity: The localized quantity string.
///   - quantity: The numeric quantity to format.
///   - locale: The locale used to localize the string and format the numeric value.
///   - precision: The precision used to format the numeric value.
/// - Returns: The localized quantity string with the requested numeric formatting.
/// - Since: 1.0.0
package func localizedQuantityString(
    _ localizedQuantity: String,
    quantity: Double,
    locale: Locale,
    precision: NumberFormatStyleConfiguration.Precision?) -> String {
        localizedQuantityString(
            localizedQuantity,
            quantity: quantity,
            locale: locale,
            precision: precision,
            replacing: quantity.localizedQuantityNumber(locale: locale, precision: .none))
    }

package extension String {
    /// Formats this string with C varargs using the active locale.
    ///
    /// - Parameter arguments: The format arguments to apply.
    /// - Returns: A formatted string.
    /// - Since: 1.0.0
    func withArguments(_ arguments: CVarArg...) -> String {
        .init(format: self, locale: Localization.standard.locale, arguments: arguments)
    }
}

private extension Double {
    /// Formats this value for insertion into a localized quantity string.
    ///
    /// - Parameters:
    ///   - locale: The locale used to format the numeric value.
    ///   - precision: The precision used to format the numeric value.
    /// - Returns: A locale-aware number string.
    /// - Since: 1.0.0
    func localizedQuantityNumber(
        locale: Locale,
        precision: NumberFormatStyleConfiguration.Precision?) -> String {
        formatted(.number.locale(locale).precision(precision ?? .quantityDefault))
    }

    /// Returns the value of this number as it is displayed.
    ///
    /// - Parameter precision: The precision used to format the numeric value.
    /// - Returns: The rounded value, or this value if it is not finite.
    /// - Since: 1.0.0
    func rounded(toDisplayed precision: NumberFormatStyleConfiguration.Precision?) -> Double {
        // Format in a fixed locale, so that `Double` can read the digits back.
        let number = formatted(
            .number
                .locale(Locale(identifier: "en_US_POSIX"))
                .grouping(.never)
                .precision(precision ?? .quantityDefault))

        return Double(number) ?? self
    }

    /// Formats this value the way the string catalog quantity entries do today.
    ///
    /// - Parameter locale: The locale used to format the value.
    /// - Returns: The catalog-formatted number string.
    /// - Since: 1.0.0
    func formattedForStringCatalog(locale: Locale) -> String {
        String(format: "%.3f", locale: locale, arguments: [self])
    }
}

private extension NumberFormatStyleConfiguration.Precision {
    /// The precision of a quantity when none is given: up to three decimals.
    ///
    /// - Since: 1.0.0
    static var quantityDefault: Self { .fractionLength(0...3) }
}

private func localizedQuantityString(
    _ localizedQuantity: String,
    quantity: Double,
    locale: Locale,
    precision: NumberFormatStyleConfiguration.Precision?,
    replacing number: String) -> String {
        localizedQuantity.replacingFirstNumber(
            number,
            with: quantity.localizedQuantityNumber(locale: locale, precision: precision))
    }

private extension String {
    /// Replaces the first occurrence of a formatted number.
    ///
    /// Part of a longer number does not match. When a catalog formats 33 as
    /// "33.0", the string stays as it is instead of becoming "33.00.0".
    ///
    /// - Parameters:
    ///   - number: The number to replace.
    ///   - replacement: The replacement text.
    /// - Returns: A string with the first occurrence replaced.
    /// - Since: 1.0.0
    func replacingFirstNumber(_ number: String, with replacement: String) -> String {
        let number = NSRegularExpression.escapedPattern(for: number)
        let pattern = #"(?<!\p{Nd}[.,٫]?)\#(number)(?![.,٫]?\p{Nd})"#
        guard let range = range(of: pattern, options: .regularExpression) else {
            return self
        }

        return replacingCharacters(in: range, with: replacement)
    }
}
