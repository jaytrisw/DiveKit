import DiveKitCore
import DiveKitInternal

/// Allows `NarcoticTreatment` to be an input of a log message.
///
/// - Since: 1.0.0
extension NarcoticTreatment: LogDescribable {
    /// The gas and its potency relative to nitrogen.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "\(gas.logDescription) potency \(potency.value)"
    }
}

/// Allows `OxygenExposure.Model` to be an input of a log message.
///
/// - Since: 1.0.0
extension OxygenExposure.Model: LogDescribable {
    /// The word `model`.
    ///
    /// A model holds only closures, so nothing tells one from another.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "model"
    }
}

/// Allows `Buhlmann.Table` to be part of a log message.
///
/// - Since: 1.0.0
extension Buhlmann.Table: LogDescribable {
    /// The table's name, or the size of a table that DiveKit does not provide.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        self == .zhl16c ? "zhl16c" : "custom table of \(rows.count) rows"
    }
}

/// Allows `BuhlmannCalculator.Tissues` to be part of a log message.
///
/// - Since: 1.0.0
extension BuhlmannCalculator.Tissues: LogDescribable {
    /// The number of compartments and their table.
    ///
    /// The tensions are left out, because there are two for each compartment.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "\(compartments.count) compartments of \(table.logDescription)"
    }
}

/// Allows `BuhlmannCalculator.Settings` to follow the configuration in a log message.
///
/// - Since: 1.0.0
extension BuhlmannCalculator.Settings: LogDescribable {
    /// Every setting, in the order of the properties.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        [
            table.logDescription,
            "gradient factors \(gradientFactors.low.value) and \(gradientFactors.high.value)",
            "ascent at \(ascent.rate.value) per minute",
            "stops every \(ascent.stopInterval.value)",
            "last stop at \(ascent.lastStop.value)",
            "water vapor \(waterVapor.value) atm",
            "switches at \(switchPartialPressure.logDescription)"
        ].joined(separator: ", ")
    }
}
