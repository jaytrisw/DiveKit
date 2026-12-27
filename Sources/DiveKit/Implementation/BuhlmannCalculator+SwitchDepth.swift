import Foundation
import DiveKitCore

extension BuhlmannCalculator {
    /// Returns the depth to switch to a gas at, removing floating-point rounding
    /// from its maximum operating depth.
    ///
    /// The calculated depth can miss an exact one by rounding, such as
    /// 14.999999999999996 m for 15 m, and the switch would then wait for the next
    /// stop. A maximum operating depth within `1e-12` times itself of the starting
    /// depth, the stop at or below it, or the stop at or above it is replaced by
    /// the first of those that matches.
    ///
    /// - Parameters:
    ///   - maximumOperatingDepth: The gas's maximum operating depth, in the
    ///     configured units.
    ///   - depth: The depth at the start of the ascent.
    /// - Returns: The matching depth, or `maximumOperatingDepth` unchanged if none
    ///   matches, even if it is negative.
    func switchDepth(at maximumOperatingDepth: Double, from depth: Depth) -> Depth {
        let grid = StopGrid(settings.ascent)
        return [
            depth.value,
            grid.stop(atOrBelow: maximumOperatingDepth),
            grid.stop(atOrAbove: maximumOperatingDepth)
        ]
            .first { abs($0 - maximumOperatingDepth) <= 1e-12 * maximumOperatingDepth }
            .map { .init($0) } ?? .init(maximumOperatingDepth)
    }
}
