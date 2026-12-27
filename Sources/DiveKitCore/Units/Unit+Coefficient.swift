import Foundation

// These do not use Foundation's `UnitMass`, `UnitPressure`, and `UnitVolume`,
// which round their factors to about six digits.

public extension Depth.Unit {
    /// The number of meters in one of this unit.
    ///
    /// One foot is exactly 0.3048 m, from Appendix B of NIST Special
    /// Publication 811, *Guide for the Use of the International System of Units
    /// (SI)* (2008).
    ///
    /// - Since: 1.0.0
    var coefficient: Double {
        switch self {
            case .feet: 0.3048
            case .meters: 1
        }
    }
}

public extension Mass.Unit {
    /// The number of kilograms in one of this unit.
    ///
    /// One pound is exactly 0.45359237 kg, from Appendix B of NIST Special
    /// Publication 811, *Guide for the Use of the International System of Units
    /// (SI)* (2008).
    ///
    /// - Since: 1.0.0
    var coefficient: Double {
        switch self {
            case .pounds: 0.45359237
            case .kilograms: 1
        }
    }
}

public extension Pressure.Unit {
    /// The number of bars in one of this unit.
    ///
    /// One atmosphere is exactly 101325 Pa, from Appendix B of NIST Special
    /// Publication 811, *Guide for the Use of the International System of Units
    /// (SI)* (2008).
    ///
    /// The appendix rounds psi, so it is derived here from the exact pound,
    /// inch, and standard gravity. One psi is the weight of a pound, 0.45359237
    /// kg × 9.80665 m/s² = 4.4482216152605 N, on a square inch, 0.0254 m ×
    /// 0.0254 m. One bar on that area is 64.516 N.
    ///
    /// - Since: 1.0.0
    var coefficient: Double {
        switch self {
            case .psi: 4.4482216152605 / 64.516
            case .bar: 1
            case .atmospheres: 1.01325
        }
    }
}

public extension Volume.Unit {
    /// The number of liters in one of this unit.
    ///
    /// Appendix B of NIST Special Publication 811, *Guide for the Use of the
    /// International System of Units (SI)* (2008), rounds the cubic foot, so it
    /// is derived here from the exact foot: (3.048 dm)³ = 28.316846592 L.
    ///
    /// - Since: 1.0.0
    var coefficient: Double {
        switch self {
            case .cubicFeet: 28.316846592
            case .liters: 1
        }
    }
}

public extension RateUnit {
    /// The number of base units per minute in one of this unit.
    ///
    /// The base unit is the one `BaseUnit` uses, such as bars for a pressure
    /// rate.
    ///
    /// - Since: 1.0.0
    var coefficient: Double {
        switch self {
            case let .perMinute(unit): unit.coefficient
        }
    }
}
