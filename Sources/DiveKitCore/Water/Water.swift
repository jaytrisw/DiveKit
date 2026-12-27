import Foundation

/// A water model used for density and pressure calculations.
///
/// `Water` stores closures so one model can produce unit-specific weight and
/// pressure values for both metric and imperial configurations.
///
/// - Since: 1.0.0
public struct Water: Sendable {
    /// Produces the water weight density for a unit system.
    ///
    /// - Since: 1.0.0
    public let weight: @Sendable (Units) -> Weight

    /// Produces the pressure increase model for a unit system.
    ///
    /// - Since: 1.0.0
    public let pressure: @Sendable (Units) -> Pressure

    /// Creates a water model.
    ///
    /// Each closure can return a value in any unit. Calculations convert it to
    /// the units of their configuration.
    ///
    /// - Parameters:
    ///   - weight: A closure that returns water weight density for a unit system.
    ///   - pressure: A closure that returns pressure increase for a unit system.
    ///
    /// ```swift
    /// // Brackish water of 1.01 kg/L, where one atmosphere is
    /// // 101325 Pa / (1010 kg/m³ × 9.80665 m/s²) = 10.23 m.
    /// let brackish = Water(
    ///     weight: { _ in
    ///         Water.Weight(1.01, unit: .kilograms, per: .liters)
    ///     },
    ///     pressure: { _ in
    ///         Water.Pressure(increase: .init(value: 10.23, unit: .meters))
    ///     })
    /// ```
    ///
    /// - Since: 1.0.0
    public init(
        weight: @escaping @Sendable (Units) -> Weight,
        pressure: @escaping @Sendable (Units) -> Pressure) {
            self.weight = weight
            self.pressure = pressure
        }
}
