import Foundation
import DiveKitCore

// Foundation's `UnitMass`, `UnitPressure`, and `UnitVolume` round their factors
// to about six digits. These follow the exact definitions of each unit.

package extension Depth.Unit {
    /// The number of meters in one unit.
    ///
    /// - Since: 1.0.0
    var meters: Double {
        switch self {
            case .feet: 0.3048
            case .meters: 1
        }
    }
}

package extension Mass.Unit {
    /// The number of kilograms in one unit.
    ///
    /// - Since: 1.0.0
    var kilograms: Double {
        switch self {
            case .pounds: 0.45359237
            case .kilograms: 1
        }
    }
}

package extension Pressure.Unit {
    /// The number of bars in one unit.
    ///
    /// One psi is the weight of a pound, 0.45359237 kg × 9.80665 m/s² =
    /// 4.4482216152605 N, on a square inch, 0.0254 m × 0.0254 m. One bar on
    /// that area is 64.516 N.
    ///
    /// - Since: 1.0.0
    var bars: Double {
        switch self {
            case .psi: 4.4482216152605 / 64.516
            case .bar: 1
            case .atmospheres: 1.01325
        }
    }
}

package extension Volume.Unit {
    /// The number of liters in one unit.
    ///
    /// - Since: 1.0.0
    var liters: Double {
        switch self {
            case .cubicFeet: 28.316846592
            case .liters: 1
        }
    }
}
