import Foundation

public extension DecimalResult {
    /// Returns the result converted to another unit.
    ///
    /// Converting to the unit the result already has returns it unchanged.
    ///
    /// ```swift
    /// let maximumDepth = try calculator.maximumOperatingDepth(
    ///     for: 1.4,
    ///     in: .enrichedAir(0.32))
    /// let feet = maximumDepth.result.converted(to: .feet)
    /// ```
    ///
    /// - Parameter unit: The unit to convert to.
    /// - Returns: The same quantity, in `unit`.
    /// - Note: A converted depth keeps the water model it was calculated with. A
    ///   configuration in the other unit system gives a slightly different
    ///   pressure at that depth. For example, a maximum operating depth in feet
    ///   that is converted to meters can exceed its oxygen limit in a metric
    ///   configuration. Calculate and check a limit with the same configuration,
    ///   and convert it only for display.
    /// - Since: 1.0.0
    func converted(to unit: Decimal.Unit) -> Self {
        .init(Decimal(value).converted(from: self.unit, to: unit).value, unit: unit)
    }
}

public extension DecimalResultRepresentable {
    /// Returns the value converted from one unit to another.
    ///
    /// The value does not store a unit, so the caller states the one it is in.
    /// Converting to the same unit returns the value unchanged. The value is
    /// not validated, and NaN and infinity stay as they are.
    ///
    /// ```swift
    /// let fillPressure = Pressure(3000).converted(from: .psi, to: .bar)
    /// ```
    ///
    /// - Parameters:
    ///   - unit: The unit the value is in.
    ///   - target: The unit to convert to.
    /// - Returns: The same quantity, in `target`.
    /// - Note: This converts only the number. A converted depth can give a
    ///   slightly different pressure, because metric and imperial water models
    ///   use different depths per atmosphere. A converted `Tank.Size` volume
    ///   does not describe the same tank, because liters measure its water
    ///   capacity and cubic feet its gas capacity.
    /// - Since: 1.0.0
    func converted(from unit: Unit, to target: Unit) -> Self {
        guard unit != target else { return self }
        return .init(value * unit.coefficient / target.coefficient)
    }
}
