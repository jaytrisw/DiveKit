import Foundation
@_spi(Experimental) import DiveKitCore

@_spi(Experimental)
public extension OxygenExposure {
    /// The equations that accumulate oxygen exposure over a dive.
    ///
    /// `OxygenExposure.Model` is a protocol witness: use the built-in model,
    /// ``baker``, or create one from closures to supply other equations. The
    /// properties can be replaced one at a time, so a custom model can keep
    /// half of a built-in one.
    ///
    /// `GasCalculator` calls each closure once per segment with a duration above
    /// zero, in order, with the total so far. The exception is
    /// ``centralNervousSystem``, which is not called again after it returns
    /// `nil`. Every input is finite and nonnegative. A returned total that is
    /// negative or not finite makes the calculation throw `Error.range`.
    ///
    /// A model sees only oxygen pressure, time, and one running total for each
    /// measure. It cannot account for workload, immersion, or a longer exposure
    /// history.
    ///
    /// ```swift
    /// let baker = OxygenExposure.Model.baker
    /// var model = baker
    /// model.centralNervousSystem = { accumulated, oxygen, duration in
    ///     // Baker's model ends at 1.6 atmospheres. Above that, up to 1.61, this
    ///     // counts the whole segment against the 45-minute limit at 1.6, which
    ///     // overstates a changing pressure.
    ///     baker.centralNervousSystem(accumulated, oxygen, duration)
    ///         ?? (max(oxygen.from, oxygen.to) <= 1.61 ? accumulated + duration / 45 : nil)
    /// }
    /// ```
    ///
    /// - Since: 1.0.0
    struct Model: Sendable {
        /// Returns the oxygen toxicity units (OTU) accumulated by the end of a
        /// segment.
        ///
        /// - Parameters:
        ///   - accumulated: The total before the segment, in OTU.
        ///   - oxygen: The oxygen partial pressures at the start and end of the
        ///     segment, in atmospheres. They are equal at a constant depth.
        ///   - duration: The segment duration, in minutes.
        /// - Returns: The total after the segment, in OTU.
        /// - Since: 1.0.0
        public var toxicityUnits: @Sendable (
            _ accumulated: Double,
            _ oxygen: (from: Double, to: Double),
            _ duration: Double) -> Double

        /// Returns the central nervous system (CNS) fraction accumulated by the
        /// end of a segment.
        ///
        /// After this returns `nil`, it is not called for the rest of the
        /// profile.
        ///
        /// - Parameters:
        ///   - accumulated: The fraction before the segment, where `1` is 100%.
        ///   - oxygen: The oxygen partial pressures at the start and end of the
        ///     segment, in atmospheres. They are equal at a constant depth.
        ///   - duration: The segment duration, in minutes.
        /// - Returns: The fraction after the segment, or `nil` if the model does
        ///   not cover an oxygen pressure in the segment.
        /// - Since: 1.0.0
        public var centralNervousSystem: @Sendable (
            _ accumulated: Double,
            _ oxygen: (from: Double, to: Double),
            _ duration: Double) -> Double?

        /// Creates a model from closures.
        ///
        /// - Parameters:
        ///   - toxicityUnits: Returns the oxygen toxicity units after a segment.
        ///     See ``toxicityUnits``.
        ///   - centralNervousSystem: Returns the central nervous system fraction
        ///     after a segment, or `nil` if the model does not cover it. See
        ///     ``centralNervousSystem``.
        ///
        /// ```swift
        /// let model = OxygenExposure.Model(
        ///     toxicityUnits: OxygenExposure.Model.baker.toxicityUnits,
        ///     centralNervousSystem: { accumulated, oxygen, duration in
        ///         max(oxygen.from, oxygen.to) <= 1.6 ? accumulated + duration / 45 : nil
        ///     })
        /// ```
        ///
        /// - Since: 1.0.0
        public init(
            toxicityUnits: @escaping @Sendable (
                _ accumulated: Double,
                _ oxygen: (from: Double, to: Double),
                _ duration: Double) -> Double,
            centralNervousSystem: @escaping @Sendable (
                _ accumulated: Double,
                _ oxygen: (from: Double, to: Double),
                _ duration: Double) -> Double?) {
                    self.toxicityUnits = toxicityUnits
                    self.centralNervousSystem = centralNervousSystem
                }
    }
}
