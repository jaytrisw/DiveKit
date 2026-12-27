import DiveKitCore

/// A value with a short description for log messages.
///
/// The description is in English, whatever the locale. `String(describing:)` is
/// too long for a log message, because it includes module names, every nested
/// type, and closures.
///
/// - Since: 1.0.0
package protocol LogDescribable {
    /// The description of the value in a log message.
    ///
    /// - Since: 1.0.0
    var logDescription: String { get }
}

package extension LogDescribable where Self: DecimalRepresentable {
    /// The number, without a unit, because the value does not have one.
    ///
    /// - Since: 1.0.0
    var logDescription: String {
        "\(value)"
    }
}

package extension LogDescribable where Self: UnitRepresentable {
    /// The name of the unit's case, such as `meters`.
    ///
    /// - Since: 1.0.0
    var logDescription: String {
        "\(self)"
    }
}
