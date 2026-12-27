import Foundation

/// The oxygen a diver takes on during one dive, as pulmonary and central
/// nervous system exposures.
///
/// The exposure covers the profile it was calculated from and nothing else. It
/// does not include earlier dives, recovery at the surface, or daily limits.
///
/// - Warning: An exposure below a model's limit is not necessarily safe.
///   DiveKit's calculations have not been validated for planning real dives.
///
/// - Important: This is an experimental API. Opt in with
///   `@_spi(Experimental) import DiveKit`.
///
/// - Since: 1.0.0
public struct OxygenExposure: ResultRepresentable, Equatable {
    /// The pulmonary dose, in oxygen toxicity units (OTU).
    ///
    /// Breathing oxygen at 1 atmosphere for one minute gives 1 OTU.
    ///
    /// - Since: 1.0.0
    public let toxicityUnits: Double

    /// The central nervous system (CNS) exposure.
    ///
    /// - Since: 1.0.0
    public let centralNervousSystem: CentralNervousSystem

    /// Creates an exposure without validation.
    ///
    /// - Parameters:
    ///   - toxicityUnits: The pulmonary dose, in oxygen toxicity units.
    ///   - centralNervousSystem: The central nervous system exposure.
    /// - Since: 1.0.0
    package init(toxicityUnits: Double, centralNervousSystem: CentralNervousSystem) {
        self.toxicityUnits = toxicityUnits
        self.centralNervousSystem = centralNervousSystem
    }
}

public extension OxygenExposure {
    /// A central nervous system exposure, or the reason there is none.
    ///
    /// - Since: 1.0.0
    enum CentralNervousSystem: Sendable, Equatable {
        /// The fraction of the model's exposure limit, where `1` is 100%.
        ///
        /// The fraction is not capped, so it is greater than `1` when the
        /// profile exceeds the limit.
        ///
        /// - Since: 1.0.0
        case fraction(Double)

        /// The model does not cover an oxygen pressure in the profile.
        ///
        /// Carries the first segment the model could not cover.
        ///
        /// - Since: 1.0.0
        case undefined(DiveSegment)
    }
}
