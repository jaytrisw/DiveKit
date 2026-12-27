import Foundation

/// The surface pressure DiveKit assumes, and conversions between depth and
/// ambient pressure.
///
/// DiveKit fixes the surface at one atmosphere, as at sea level, and does not
/// model altitude. Conversions between depth and ambient pressure go through
/// here, but the equivalent air and narcotic depths, the conversions of air
/// volume to and from the surface, surface air consumption, and respiratory
/// minute volume also assume a surface of one atmosphere. Modeling altitude
/// would change them too.
///
/// - Since: 1.0.0
package enum Surface {
    /// The surface pressure, in atmospheres.
    ///
    /// - Since: 1.0.0
    package static var pressure: Double { 1 }

    /// Returns the ambient pressure at a depth, in atmospheres.
    ///
    /// - Parameters:
    ///   - depth: The depth, in the units of `increase`.
    ///   - increase: The depth per atmosphere, already validated.
    /// - Returns: `pressure + depth / increase`.
    /// - Since: 1.0.0
    package static func ambientPressure(atDepth depth: Double, increase: Double) -> Double {
        pressure + depth / increase
    }

    /// Returns the depth at an ambient pressure, negative above the surface.
    ///
    /// - Parameters:
    ///   - ambientPressure: The ambient pressure, in atmospheres.
    ///   - increase: The depth per atmosphere, already validated.
    /// - Returns: `(ambientPressure − pressure) × increase`.
    /// - Since: 1.0.0
    package static func depth(atAmbientPressure ambientPressure: Double, increase: Double) -> Double {
        (ambientPressure - pressure) * increase
    }
}
