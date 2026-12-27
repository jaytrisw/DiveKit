import Foundation
import DiveKitCore
import DiveKitInternal

/// A calculator for physics-based diving calculations.
///
/// `PhysicsCalculator` provides methods for calculating pressure, volume changes,
/// and relationships between depth and gas behavior based on physical laws.
///
/// All calculations are performed using the provided configuration.
///
/// - Important: Surface pressure is fixed at one atmosphere, as at sea level.
///   DiveKit does not model altitude, so do not rely on results that depend
///   on ambient pressure at altitude.
///
/// - Warning: These calculations have not been validated for planning real
///   dives. Do not use them as a substitute for a dive computer, published
///   tables, or training.
///
/// - Since: 1.0.0
public final class PhysicsCalculator: ConfigurationProviding, Sendable {

    /// The configuration used for all calculations.
    ///
    /// - Since: 1.0.0
    public let configuration: Configuration

    /// Creates a new physics calculator.
    ///
    /// - Parameter configuration: The configuration used for calculations.
    ///
    /// ```swift
    /// let calculator = PhysicsCalculator(configuration: configuration)
    /// ```
    ///
    /// - Since: 1.0.0
    required public init(configuration: Configuration) {
        self.configuration = configuration
    }
}

extension PhysicsCalculator: PhysicsCalculating {
    /// Calculates the gauge pressure at a given depth.
    ///
    /// - Parameter depth: The depth at which to calculate gauge pressure.
    /// - Returns: A calculation containing the gauge pressure.
    /// - Throws: `Error.negative` if `depth` is negative,
    ///   or `Error.range` if `depth` or the result is not finite, or if the
    ///   water model's pressure increase is not finite or not greater than zero.
    ///
    /// ```swift
    /// let pressure = try calculator.gaugePressure(at: 30)
    /// ```
    ///
    /// - Note: Gauge pressure excludes surface atmospheric pressure.
    /// - Since: 1.0.0
    public func gaugePressure(
        at depth: Depth) throws(DiveKit.Error) -> Calculation<DecimalResult<Pressure>> {
            let callSite: CallSite = .from(self)
            return try Log.standard.calculation(callSite, configuration, [depth]) { () throws(DiveKit.Error) in
                try configuration.gaugePressure(at: depth, callSite)
            }
        }

    /// Calculates the volume of air at depth from a known surface volume.
    ///
    /// This applies Boyle's law, reducing volume as pressure increases.
    ///
    /// - Parameters:
    ///   - depth: The target depth.
    ///   - volume: The volume at the surface.
    /// - Returns: A calculation containing the compressed volume at depth.
    /// - Throws: `Error.negative` if `volume` or `depth` is negative,
    ///   or `Error.range` if `volume`, `depth`, or the absolute pressure is not
    ///   finite, or if the water model's pressure increase is not finite or not
    ///   greater than zero.
    ///
    /// ```swift
    /// let volumeAtDepth = try calculator.airVolumeFromSurface(
    ///     to: 30,
    ///     with: 12)
    /// ```
    ///
    /// - Note: Absolute pressure is calculated using the receiver's water and
    ///   unit configuration.
    /// - Since: 1.0.0
    public func airVolumeFromSurface(
        to depth: Depth,
        with volume: Volume) throws(DiveKit.Error) -> Calculation<DecimalResult<Volume>> {
            let callSite: CallSite = .from(self)
            return try Log.standard.calculation(callSite, configuration, [depth, volume]) { () throws(DiveKit.Error) in
                try volume
                    .validatedFiniteNonNegative(callSite)
                    .with { () throws(DiveKit.Error) in
                        try configuration.atmospheresAbsolute(at: depth, callSite)
                    }
                    .map { $0.first.value / $0.second.result.value }
                    .map { .decimal($0, unit: \.volume, from: configuration) }
            }
        }

    /// Calculates the surface-equivalent volume of air from a given depth.
    ///
    /// This applies Boyle's law, increasing volume as pressure decreases.
    ///
    /// - Parameters:
    ///   - depth: The starting depth.
    ///   - volume: The volume at depth.
    /// - Returns: A calculation containing the expanded surface volume.
    /// - Throws: `Error.negative` if `volume` or `depth` is negative,
    ///   or `Error.range` if `volume`, `depth`, or the result is not finite,
    ///   or if the water model's pressure increase is not finite or not
    ///   greater than zero.
    ///
    /// ```swift
    /// let surfaceVolume = try calculator.airVolumeToSurface(
    ///     from: 30,
    ///     with: 6)
    /// ```
    ///
    /// - Note: Absolute pressure is calculated using the receiver's water and
    ///   unit configuration.
    /// - Since: 1.0.0
    public func airVolumeToSurface(
        from depth: Depth,
        with volume: Volume) throws(DiveKit.Error) -> Calculation<DecimalResult<Volume>> {
            let callSite: CallSite = .from(self)
            return try Log.standard.calculation(callSite, configuration, [depth, volume]) { () throws(DiveKit.Error) in
                try volume
                    .validatedFiniteNonNegative(callSite)
                    .with { () throws(DiveKit.Error) in
                        try configuration.atmospheresAbsolute(at: depth, callSite)
                    }
                    .map { $0.first.value * $0.second.result.value }
                    .validatedFinite(callSite)
                    .map { .decimal($0, unit: \.volume, from: configuration) }
            }
        }

    /// Calculates the absolute pressure (ATA) at a given depth.
    ///
    /// Absolute pressure includes both surface atmospheric pressure and the
    /// pressure exerted by the surrounding water.
    ///
    /// - Parameter depth: The depth at which to calculate pressure.
    /// - Returns: A calculation containing the absolute pressure.
    /// - Throws: `Error.negative` if `depth` is negative,
    ///   or `Error.range` if `depth` or the result is not finite, or if the
    ///   water model's pressure increase is not finite or not greater than zero.
    ///
    /// ```swift
    /// let pressure = try calculator.atmospheresAbsolute(at: 30)
    /// ```
    ///
    /// - Note: The added `1` represents one atmosphere of surface pressure.
    /// - Since: 1.0.0
    public func atmospheresAbsolute(
        at depth: Depth) throws(DiveKit.Error) -> Calculation<DecimalResult<Pressure>> {
            let callSite: CallSite = .from(self)
            return try Log.standard.calculation(callSite, configuration, [depth]) { () throws(DiveKit.Error) in
                try configuration.atmospheresAbsolute(at: depth, callSite)
            }
        }

    /// Calculates the change in pressure between two depths.
    ///
    /// - Parameters:
    ///   - firstDepth: The starting depth.
    ///   - secondDepth: The ending depth.
    /// - Returns: A calculation containing the pressure difference.
    /// - Throws: `Error.negative` if either depth is negative,
    ///   or `Error.range` if either depth or either absolute pressure is not
    ///   finite, or if the water model's pressure increase is not finite or
    ///   not greater than zero.
    ///
    /// ```swift
    /// let delta = try calculator.pressureChange(
    ///     from: 10,
    ///     to: 30)
    /// ```
    ///
    /// - Note: The result is negative when `secondDepth` is shallower than
    ///   `firstDepth`.
    /// - Since: 1.0.0
    public func pressureChange(
        from firstDepth: Depth,
        to secondDepth: Depth) throws(DiveKit.Error) -> Calculation<DecimalResult<Pressure>> {
            let callSite: CallSite = .from(self)
            return try Log.standard.calculation(callSite, configuration, [firstDepth, secondDepth]) { () throws(DiveKit.Error) in
                try configuration.atmospheresAbsolute(at: firstDepth, callSite)
                    .with { () throws(DiveKit.Error) in
                        try configuration.atmospheresAbsolute(at: secondDepth, callSite)
                    }
                    .map { $0.second.result.value - $0.first.result.value }
                    .map { .decimal($0, unit: .atmospheres, configuration: configuration) }
            }
        }
}
