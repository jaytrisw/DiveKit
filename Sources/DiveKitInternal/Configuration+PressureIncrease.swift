import Foundation
import DiveKitCore

package extension Configuration {
    /// Returns the water model's depth increase per atmosphere, validated for use
    /// in depth and pressure conversions.
    ///
    /// A water model that declares another depth unit is converted.
    ///
    /// - Parameter callSite: The location where the calculation was requested.
    /// - Returns: The depth increase equivalent to one atmosphere, in the
    ///   configuration's depth unit.
    /// - Throws: ``DiveKitCore/Error/range(_:_:)`` with an upper bound if the
    ///   increase is not finite, or with a lower bound if it is not greater than zero.
    ///
    /// ```swift
    /// let increase = try configuration.pressureIncrease(callSite)
    /// ```
    ///
    /// - Since: 1.0.0
    func pressureIncrease(_ callSite: CallSite) throws(Error) -> Double {
        try water.pressure(units).increase.value(in: units.depth)
            .validatedFinite(callSite)
            .validate(using: .greater(than: 0)) { .range(.lowerBound($0, 0), callSite) }
    }

    /// Returns the water model's weight per unit volume, validated for use in
    /// buoyancy and volume calculations.
    ///
    /// A water model that declares other mass or volume units is converted.
    ///
    /// - Parameter callSite: The location where the calculation was requested.
    /// - Returns: The weight of one unit of displaced water in the
    ///   configuration's mass and volume units.
    /// - Throws: ``DiveKitCore/Error/range(_:_:)`` with an upper bound if the
    ///   weight is not finite, or with a lower bound if it is not greater than zero.
    ///
    /// ```swift
    /// let weight = try configuration.waterWeight(callSite)
    /// ```
    ///
    /// - Since: 1.0.0
    func waterWeight(_ callSite: CallSite) throws(Error) -> Double {
        try water.weight(units).value(in: units.mass, per: units.volume)
            .validatedFinite(callSite)
            .validate(using: .greater(than: 0)) { .range(.lowerBound($0, 0), callSite) }
    }
}

private extension Water.Pressure.Increase {
    /// Returns the depth interval in `unit`.
    func value(in unit: Depth.Unit) -> Double {
        guard self.unit != unit else { return value }
        return value * self.unit.meters / unit.meters
    }
}

private extension Water.Weight {
    /// Returns the density in `unit` per `volume`.
    func value(in unit: Mass.Unit, per volume: Volume.Unit) -> Double {
        guard self.unit != unit || self.volume != volume else { return value }
        return value * (self.unit.kilograms / unit.kilograms) * (volume.liters / self.volume.liters)
    }
}

// These factors are exact by definition. Foundation's `UnitMass` and
// `UnitVolume` round theirs to six digits.

private extension Depth.Unit {
    /// The number of meters in one unit.
    var meters: Double {
        switch self {
            case .feet: 0.3048
            case .meters: 1
        }
    }
}

private extension Mass.Unit {
    /// The number of kilograms in one unit.
    var kilograms: Double {
        switch self {
            case .pounds: 0.45359237
            case .kilograms: 1
        }
    }
}

private extension Volume.Unit {
    /// The number of liters in one unit.
    var liters: Double {
        switch self {
            case .cubicFeet: 28.316846592
            case .liters: 1
        }
    }
}
