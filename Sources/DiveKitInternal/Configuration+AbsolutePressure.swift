import Foundation
import DiveKitCore

package extension Configuration {
    /// Calculates the gauge pressure at a given depth.
    ///
    /// Gauge pressure represents the pressure increase caused by the surrounding
    /// water relative to surface pressure.
    ///
    /// - Parameters:
    ///   - depth: The depth at which to calculate gauge pressure.
    ///   - callSite: The location where the calculation was requested.
    /// - Returns: A calculation containing the gauge pressure at `depth`.
    /// - Throws: ``DiveKitCore/Error/negative(_:_:)`` if `depth` is negative, or
    ///   ``DiveKitCore/Error/range(_:_:)`` if `depth` or the result is not finite,
    ///   or if the water model's pressure increase is not finite or not greater
    ///   than zero.
    ///
    /// ```swift
    /// let result = try configuration.gaugePressure(
    ///     at: 20,
    ///     callSite)
    /// ```
    ///
    /// - Note: This result excludes surface atmospheric pressure.
    /// - Since: 1.0.0
    func gaugePressure(
        at depth: Depth,
        _ callSite: CallSite) throws(Error) -> Calculation<DecimalResult<Pressure>> {
            let increase = try pressureIncrease(callSite)
            return try depth
                .validatedFiniteNonNegative(callSite)
                .map { $0.value / increase }
                .validatedFinite(callSite)
                .map { .decimal($0, unit: .atmospheres, configuration: self) }
        }

    /// Calculates the absolute pressure at a given depth in atmospheres absolute.
    ///
    /// Absolute pressure is the sum of surface atmospheric pressure and the
    /// additional pressure caused by the surrounding water at depth.
    ///
    /// - Parameters:
    ///   - depth: The depth at which to calculate absolute pressure.
    ///   - callSite: The location where the calculation was requested.
    /// - Returns: A calculation containing the absolute pressure at `depth`.
    /// - Throws: ``DiveKitCore/Error/negative(_:_:)`` if `depth` is negative, or
    ///   ``DiveKitCore/Error/range(_:_:)`` if `depth` or the result is not finite,
    ///   or if the water model's pressure increase is not finite or not greater
    ///   than zero. This method only throws typed
    ///   domain errors forwarded from ``gaugePressure(at:_:)``.
    ///
    /// ```swift
    /// let result = try configuration.atmospheresAbsolute(
    ///     at: 20,
    ///     callSite)
    /// ```
    ///
    /// - Note: The added `1` represents surface atmospheric pressure.
    /// - Since: 1.0.0
    func atmospheresAbsolute(
        at depth: Depth,
        _ callSite: CallSite) throws(Error) -> Calculation<DecimalResult<Pressure>> {
            try gaugePressure(at: depth, callSite)
                .map { Surface.pressure + $0.result.value }
                .validatedFinite(callSite)
                .map { .decimal($0, unit: .atmospheres, configuration: self) }
        }
}
