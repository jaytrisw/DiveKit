import DiveKit
import DiveKitCore

public extension Calculation {
    /// Creates a calculation for a mock to return.
    ///
    /// ```swift
    /// let blend = Calculation<Blend<Blended>>.mock(.air, configuration: configuration)
    /// ```
    ///
    /// - Parameters:
    ///   - result: The calculated value.
    ///   - configuration: The configuration reported with `result`.
    /// - Returns: The calculation.
    /// - Since: 1.0.0
    static func mock(_ result: Result, configuration: Configuration) -> Self {
        .init(result: result, configuration: configuration)
    }

    /// Creates a calculation of a value with a unit for a mock to return.
    ///
    /// ```swift
    /// let depth = Calculation<DecimalResult<Depth>>.mock(
    ///     33.75,
    ///     unit: .meters,
    ///     configuration: configuration)
    /// ```
    ///
    /// - Parameters:
    ///   - value: The calculated value.
    ///   - unit: The unit of `value`. It is not checked against `configuration`.
    ///   - configuration: The configuration reported with the result.
    /// - Returns: The calculation.
    /// - Since: 1.0.0
    static func mock<Value: DecimalResultRepresentable>(
        _ value: Double,
        unit: Value.Unit,
        configuration: Configuration) -> Self where Result == DecimalResult<Value> {
            .init(result: .init(value, unit: unit), configuration: configuration)
        }
}
