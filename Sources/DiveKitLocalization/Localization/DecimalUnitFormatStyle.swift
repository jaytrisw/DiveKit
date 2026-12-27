import Foundation
import DiveKitCore

/// A format style for decimal values with localizable units.
///
/// Use this style with decimal domain values such as ``DiveKitCore/Depth``,
/// ``DiveKitCore/Mass``, ``DiveKitCore/Pressure``, ``DiveKitCore/Volume``,
/// and ``DiveKitCore/Rate`` to format a value and unit together.
///
/// The unit labels the value and does not convert it. `Depth(30)` in feet is
/// "30 ft", even if the 30 is in meters. Convert the value first with
/// `converted(from:to:)`.
///
/// - Since: 1.0.0
public struct DecimalUnitFormatStyle<Decimal: DecimalUnitLocalizable>: Sendable {
    /// The unit used by the format style.
    ///
    /// - Since: 1.0.0
    let unit: Decimal.Unit

    /// The localization style used by the format style.
    ///
    /// - Since: 1.0.0
    let style: LocalizationStyle

    /// The explicit locale, or `nil` to use the active DiveKit locale.
    ///
    /// - Since: 1.0.0
    let locale: Locale?

    /// The precision used to format the numeric value.
    ///
    /// - Since: 1.0.0
    let precision: NumberFormatStyleConfiguration.Precision?

    /// Creates a decimal unit format style.
    ///
    /// - Parameters:
    ///   - unit: The unit used by the format style.
    ///   - style: The localization style used by the format style.
    ///   - locale: The locale to use, or `nil` to use the active DiveKit locale.
    ///   - precision: The precision used to format the numeric value.
    ///
    /// ```swift
    /// let style = DecimalUnitFormatStyle<Depth>(
    ///     .meters,
    ///     style: .short,
    ///     locale: Locale(identifier: "en_US"),
    ///     precision: .fractionLength(1))
    /// let depth = style.format(Depth(18.5)) // "18.5 m"
    /// ```
    ///
    /// - Since: 1.0.0
    public init(
        _ unit: Decimal.Unit,
        style: LocalizationStyle,
        locale: Locale? = nil,
        precision: NumberFormatStyleConfiguration.Precision? = .none) {
            self.unit = unit
            self.style = style
            self.locale = locale
            self.precision = precision
        }

    /// Returns a copy of this style using the specified locale.
    ///
    /// - Parameter locale: The locale used to localize the unit and format the numeric value.
    /// - Returns: A format style with the specified locale.
    /// - Since: 1.0.0
    public func locale(_ locale: Locale) -> Self {
        .init(unit, style: style, locale: locale, precision: precision)
    }

    /// Returns a copy of this style using the specified precision.
    ///
    /// - Parameter precision: The precision used to format the numeric value.
    /// - Returns: A format style with the specified precision.
    /// - Since: 1.0.0
    public func precision(_ precision: NumberFormatStyleConfiguration.Precision) -> Self {
        .init(unit, style: style, locale: locale, precision: precision)
    }
}

/// Allows decimal unit format styles to be encoded and decoded.
///
/// - Since: 1.0.0
extension DecimalUnitFormatStyle: Codable {}
/// Allows decimal unit format styles to be used in hashed collections.
///
/// - Since: 1.0.0
extension DecimalUnitFormatStyle: Hashable {}
/// Allows decimal unit format styles to be compared.
///
/// - Since: 1.0.0
extension DecimalUnitFormatStyle: Equatable {}

/// Allows decimal unit format styles to be used with Swift formatting APIs.
///
/// - Since: 1.0.0
extension DecimalUnitFormatStyle: FormatStyle {
    /// Formats a decimal value with the configured unit and localization style.
    ///
    /// - Parameter value: The value to format.
    /// - Returns: A localized formatted string.
    /// - Since: 1.0.0
    public func format(_ value: Decimal) -> String {
        let locale = locale ?? Localization.standard.locale

        return Localization.standard.withLocale(locale) {
            let localizedQuantity = Localization.$formatStylePrecision.withValue(precision) {
                value.localization(for: unit, style: style)
            }

            return localizedQuantityString(
                localizedQuantity,
                quantity: value.value,
                locale: locale,
                precision: precision)
        }
    }
}
