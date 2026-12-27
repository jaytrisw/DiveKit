import Foundation

public extension Tank {
    /// The physical size and rated pressure of a tank.
    ///
    /// `Size` stores the tank volume, rated pressure, and the volume unit used
    /// to interpret the size. Liter volumes describe the tank's internal water
    /// capacity with rated pressure in bar. Cubic-foot volumes describe its
    /// rated surface gas capacity with rated pressure in PSI.
    ///
    /// - Since: 1.0.0
    struct Size: Sendable {
        /// The tank volume.
        ///
        /// - Since: 1.0.0
        public let volume: Volume

        /// The pressure at which the tank volume is rated.
        ///
        /// - Since: 1.0.0
        public let ratedPressure: Pressure

        /// The unit used for `volume`.
        ///
        /// - Since: 1.0.0
        public let unit: Volume.Unit

        /// Creates a tank size.
        ///
        /// - Parameters:
        ///   - volume: The tank volume.
        ///   - ratedPressure: The pressure at which the tank volume is rated.
        ///   - unit: The unit used for `volume`.
        ///
        /// ```swift
        /// // Holds 12 liters of water, and is rated at 232 bar.
        /// let steel12 = Tank.Size(
        ///     volume: Volume(12),
        ///     ratedPressure: Pressure(232),
        ///     unit: .liters)
        ///
        /// // Holds 77.4 cubic feet of gas at its rated 3,000 psi.
        /// let aluminum80 = Tank.Size(
        ///     volume: Volume(77.4),
        ///     ratedPressure: Pressure(3_000),
        ///     unit: .cubicFeet)
        /// ```
        ///
        /// - Since: 1.0.0
        public init(volume: Volume, ratedPressure: Pressure, unit: Volume.Unit) {
            self.volume = volume
            self.ratedPressure = ratedPressure
            self.unit = unit
        }
    }
}

/// Allows tank sizes to be compared by volume, rated pressure, and unit.
///
/// - Since: 1.0.0
extension Tank.Size: Equatable {}
