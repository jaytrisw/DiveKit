import Foundation
import DiveKitCore
import DiveKitInternal

/// The depths of an ascent's decompression stops.
///
/// The stops are the last stop and every whole number of stop intervals below
/// it. The surface is depth `0` and is not a stop. Every stop is calculated as
/// `lastStop + k × interval` for a whole number `k`, so equal stops compare equal.
///
/// Each lookup searches for `k` by bisection, starting from an estimate. The
/// number of steps is bounded by the precision of a `Double`, whatever the depth
/// and interval.
struct StopGrid {
    /// The shallowest stop.
    let lastStop: Double

    /// The depth between stops.
    let interval: Double

    /// Creates the stop grid of an ascent.
    init(_ ascent: AscentProfile) {
        lastStop = ascent.lastStop.value
        interval = ascent.stopInterval.value
    }

    /// Returns the shallowest stop that is not shallower than `depth`, or the
    /// surface for the surface.
    func stop(atOrBelow depth: Double) -> Double {
        depth > 0 ? boundary(near: depth) { $0 >= depth }.deeper : .zero
    }

    /// Returns the deepest stop that is not deeper than `depth`, or the surface
    /// if there is none.
    func stop(atOrAbove depth: Double) -> Double {
        boundary(near: depth) { $0 > depth }.shallower
    }

    /// Returns the deepest stop that is shallower than `depth`, or the surface if
    /// there is none.
    func nextStop(from depth: Double) -> Double {
        boundary(near: depth) { $0 >= depth }.shallower
    }

    /// Returns the shallowest stop whose ambient pressure is at least `pressure`,
    /// or the surface if its pressure already is.
    ///
    /// Pressures are compared rather than depths, because converting `pressure`
    /// to a depth can round it to just below a stop that has that pressure.
    ///
    /// - Parameters:
    ///   - pressure: The tolerated ambient pressure, in atmospheres.
    ///   - increase: The depth per atmosphere, already validated.
    /// - Returns: The stop, or infinity if no finite depth has that pressure.
    func shallowestStop(tolerating pressure: Double, increase: Double) -> Double {
        guard pressure > Surface.pressure else { return .zero }
        let ceiling = Surface.depth(atAmbientPressure: pressure, increase: increase)
        guard ceiling.isFinite else { return .infinity }
        return boundary(near: ceiling) { Surface.ambientPressure(atDepth: $0, increase: increase) >= pressure }.deeper
    }
}

private extension StopGrid {
    /// Returns the two neighboring stops between which `isPast` becomes true.
    ///
    /// - Parameters:
    ///   - depth: A finite depth close to the boundary.
    ///   - isPast: Whether a stop is past the boundary. Once true, it stays true
    ///     for every deeper stop.
    /// - Returns: The deepest stop that is not past the boundary, or the surface
    ///   if there is none, and the shallowest stop that is.
    func boundary(near depth: Double, _ isPast: (Double) -> Bool) -> (shallower: Double, deeper: Double) {
        guard !isPast(lastStop) else { return (.zero, lastStop) }
        // With an interval far below the precision of `depth`, every `Double` near it
        // is a stop. A coarser interval that is still far below it finds the same
        // stops, without overflowing the number of intervals.
        let step = Swift.max(interval, depth * 0x1p-1000)
        var shallower = Double.zero
        var deeper = Swift.max(((depth - lastStop) / step).rounded(.up), 1)
        while !isPast(lastStop + deeper * step) {
            shallower = deeper
            deeper *= 2
        }
        while true {
            let middle = (shallower + (deeper - shallower) / 2).rounded(.down)
            guard middle > shallower, middle < deeper else { break }
            if isPast(lastStop + middle * step) {
                deeper = middle
            } else {
                shallower = middle
            }
        }
        return (lastStop + shallower * step, lastStop + deeper * step)
    }
}
