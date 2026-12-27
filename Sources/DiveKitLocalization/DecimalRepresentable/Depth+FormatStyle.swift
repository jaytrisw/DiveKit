import Foundation
import DiveKitCore

public extension FormatStyle where Self == DecimalUnitFormatStyle<Depth> {
    /// Creates a format style for depth values.
    ///
    /// The unit labels the value and does not convert it. Convert the value
    /// first with `converted(from:to:)`.
    ///
    /// - Parameters:
    ///   - unit: The depth unit to use.
    ///   - style: The localization style to use.
    ///   - locale: The locale to use, or `nil` to use the active DiveKit locale.
    ///   - precision: The precision used to format the numeric value.
    /// - Returns: A depth format style.
    /// - Since: 1.0.0
    static func depth(
        _ unit: Depth.Unit,
        style: LocalizationStyle,
        locale: Locale? = nil,
        precision: NumberFormatStyleConfiguration.Precision? = .none) -> Self {
            .init(unit, style: style, locale: locale, precision: precision)
        }
}
