import Foundation
import DiveKitCore

public extension FormatStyle where Self == DecimalUnitFormatStyle<Pressure> {
    /// Creates a format style for pressure values.
    ///
    /// The unit labels the value and does not convert it. Convert the value
    /// first with `converted(from:to:)`.
    ///
    /// - Parameters:
    ///   - unit: The pressure unit to use.
    ///   - style: The localization style to use.
    ///   - locale: The locale to use, or `nil` to use the active DiveKit locale.
    ///   - precision: The precision used to format the numeric value.
    /// - Returns: A pressure format style.
    /// - Since: 1.0.0
    static func pressure(
        _ unit: Pressure.Unit,
        style: LocalizationStyle,
        locale: Locale? = nil,
        precision: NumberFormatStyleConfiguration.Precision? = .none) -> Self {
            .init(unit, style: style, locale: locale, precision: precision)
        }
}
