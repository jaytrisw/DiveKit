import Foundation
import DiveKitCore
import DiveKitInternal

extension Buhlmann {
    /// The fixed inputs of one ascent, validated, and the rules that plan it.
    ///
    /// A ``Diver`` is a value, so abandoning a direct ascent or a group of gas
    /// switches only means continuing with an earlier copy.
    struct Ascent {
        /// The gas breathed until the first switch.
        let startingGas: Blend<Blended>

        /// The gases to switch to, deepest first, all between the last stop and
        /// the starting depth.
        let switches: [GasSwitch]

        let grid: StopGrid

        /// The ascent rate, in depth units per minute.
        let rate: Double

        let gradientFactors: GradientFactors

        /// The alveolar water vapor pressure, in atmospheres.
        let waterVapor: Double

        /// The depth per atmosphere.
        let increase: Double

        let model: Tissue.Loading
        let callSite: CallSite
    }
}

extension Buhlmann.Ascent {
    /// The longest total stop time, in minutes.
    static var maximumStopMinutes: Int { 999 }

    /// Compartments matched to their table rows.
    typealias Tissues = [[Buhlmann.Table.MatchedGas]]

    /// A gas and the depth at which it is switched to.
    struct GasSwitch: Equatable {
        let depth: Double
        let blend: Blend<Blended>
    }

    /// A diver partway through the ascent.
    struct Diver {
        var depth: Double
        var blend: Blend<Blended>
        var tissues: Tissues

        /// The ascent so far.
        var segments: [DiveSegment] = []

        /// The switches that were tried before the first stop and undone. The segments
        /// do not show them.
        var undone: [GasSwitch] = []
    }

    /// Returns the diver at the surface, after an ascent from `depth`.
    func surfaced(from depth: Double, tissues: Tissues) throws(Error) -> Diver {
        let diver = Diver(depth: depth, blend: startingGas, tissues: tissues)
        guard depth > 0 else {
            // Nothing to plan, but tissues without a finite tolerated pressure are still an error.
            _ = try toleratedPressure(of: tissues, gradientFactor: gradientFactors.high)
            return diver
        }
        let direct = try ascended(diver, to: .zero)
        guard try !tolerates(direct.tissues, .zero, gradientFactor: gradientFactors.high) else { return direct }
        return try decompressed(try ascendedToFirstStop(diver))
    }
}

// MARK: Phases

private extension Buhlmann.Ascent {
    /// Returns the diver at the first stop, after a free ascent held by the low
    /// gradient factor.
    ///
    /// The diver ascends to the limit, which is the last stop or, while a gas is
    /// left to switch to, the stop at or below its switch depth. A diver at the
    /// limit or shallower switches gas, whatever the ceiling is.
    func ascendedToFirstStop(_ diver: Diver) throws(Error) -> Diver {
        var diver = diver
        var remaining = switches[...]
        while true {
            let limit = remaining.first.map { grid.stop(atOrBelow: $0.depth) } ?? grid.lastStop
            if diver.depth > limit {
                let ceiling = grid.shallowestStop(
                    tolerating: try toleratedPressure(of: diver.tissues, gradientFactor: gradientFactors.low),
                    increase: increase)
                let target = Swift.max(ceiling, limit)
                guard target < diver.depth else { return diver }
                diver = try ascended(diver, to: target)
            } else {
                guard let next = remaining.first else { return diver }
                let stop = grid.stop(atOrAbove: next.depth)
                // Switches reached before the stop are kept or undone together. One at
                // the stop itself is handled on arrival.
                let group = remaining.prefix { $0.depth == next.depth || $0.depth > stop }
                let switched = try ascended(diver, to: stop, through: group)
                guard try tolerates(switched.tissues, stop, gradientFactor: gradientFactors.low) else {
                    // A gas switched to at the diver's own depth is breathed there anyway, so it
                    // is not undone.
                    if stop < diver.depth { diver.undone = Array(group) }
                    return diver
                }
                diver = switched
                remaining = remaining.dropFirst(group.count)
            }
        }
    }

    /// Returns the diver at `stop`, after changing to each gas of `group` at its
    /// exact switch depth on the way.
    func ascended(_ diver: Diver, to stop: Double, through group: ArraySlice<GasSwitch>) throws(Error) -> Diver {
        try ascended(
            try group.accumulate(from: diver) { (diver: Diver, gasSwitch: GasSwitch) throws(Error) in
                var arrived = try ascended(diver, to: gasSwitch.depth)
                arrived.blend = gasSwitch.blend
                return arrived
            },
            to: stop)
    }

    /// Returns the diver at the surface, after stopping at the current depth and
    /// at every shallower stop.
    func decompressed(_ diver: Diver) throws(Error) -> Diver {
        let firstStop = diver.depth
        var diver = diver
        var remainingMinutes = Self.maximumStopMinutes
        while diver.depth > 0 {
            let nextStop = grid.nextStop(from: diver.depth)
            diver.blend = gas(at: diver.depth)
            let stop = try stopped(
                diver,
                until: nextStop,
                gradientFactor: gradientFactors.factor(at: nextStop, firstStop: firstStop),
                within: remainingMinutes)
            remainingMinutes -= stop.minutes
            diver = try ascended(stop.diver, to: nextStop)
        }
        return diver
    }

    /// Returns the gas breathed at a stop: the one with the shallowest switch
    /// depth that is not shallower than the stop, or the starting gas.
    func gas(at stop: Double) -> Blend<Blended> {
        switches.last { $0.depth >= stop }?.blend ?? startingGas
    }
}

// MARK: Steps

private extension Buhlmann.Ascent {
    /// Returns the diver after a constant-rate ascent on the current gas.
    ///
    /// An ascent that continues another on the same gas extends its segment.
    func ascended(_ diver: Diver, to depth: Double) throws(Error) -> Diver {
        guard depth < diver.depth else { return diver }
        let duration = try ((diver.depth - depth) / rate).validatedFinite(callSite)
        var arrived = diver
        arrived.depth = depth
        arrived.tissues = try loaded(
            diver.tissues,
            for: duration,
            breathing: diver.blend.fractions,
            breathed: try Tissue.breathedPressures(
                from: .init(diver.depth),
                to: .init(depth),
                waterVapor: waterVapor,
                increase: increase,
                callSite))
        let previous = diver.segments.last.flatMap { $0.start != $0.end && $0.blend == diver.blend ? $0 : nil }
        if previous != nil {
            arrived.segments.removeLast()
        }
        arrived.segments.append(.init(
            unchecked: previous?.start ?? .init(diver.depth),
            end: .init(depth),
            duration: .init((previous?.duration.value ?? .zero) + duration),
            blend: diver.blend))
        return arrived
    }

    /// Returns the diver after the shortest stop, in whole minutes, at whose end
    /// the tissues tolerate `nextStop`.
    ///
    /// Every minute is checked in turn, because the tissues can tolerate the next
    /// stop at one minute and no longer do so later. Each check loads the tissues
    /// on arrival for the whole stop so far.
    func stopped(
        _ diver: Diver,
        until nextStop: Double,
        gradientFactor: GradientFactor,
        within limit: Int) throws(Error) -> (diver: Diver, minutes: Int) {
            let depth = Depth(diver.depth)
            let fractions = diver.blend.fractions
            let breathed = try Tissue.breathedPressures(
                from: depth,
                to: depth,
                waterVapor: waterVapor,
                increase: increase,
                callSite)
            for minutes in stride(from: 1, through: limit, by: 1) {
                let tissues = try loaded(diver.tissues, for: .init(minutes), breathing: fractions, breathed: breathed)
                if try tolerates(tissues, nextStop, gradientFactor: gradientFactor) {
                    var stopped = diver
                    stopped.tissues = tissues
                    stopped.segments.append(.init(unchecked: depth, end: depth, duration: .init(.init(minutes)), blend: diver.blend))
                    return (stopped, minutes)
                }
            }
            throw .range(.upperBound(.init(Self.maximumStopMinutes + 1), .init(Self.maximumStopMinutes)), callSite)
        }

    /// Returns the tissues after breathing gases at `fractions`, loaded as for
    /// ``Tissue/Compartment/loaded(for:inspired:using:)``.
    func loaded(
        _ tissues: Tissues,
        for duration: Double,
        breathing fractions: [AnyGas: Double],
        breathed: (from: Double, to: Double)) throws(Error) -> Tissues {
            // An ascent too short for a `Double` to measure loads nothing.
            guard duration > 0 else { return tissues }
            return try tissues.map { (compartment: [Buhlmann.Table.MatchedGas]) throws(Error) in
                try compartment.map { (matched: Buhlmann.Table.MatchedGas) throws(Error) in
                    .init(
                        gas: matched.gas,
                        entry: try matched.entry.loaded(
                            for: duration,
                            fraction: fractions[matched.gas] ?? .zero,
                            breathed: breathed,
                            using: model,
                            callSite),
                        limit: matched.limit)
                }
            }
        }

    /// Returns whether every compartment tolerates `depth`.
    func tolerates(_ tissues: Tissues, _ depth: Double, gradientFactor: GradientFactor) throws(Error) -> Bool {
        try toleratedPressure(of: tissues, gradientFactor: gradientFactor) <= Surface.ambientPressure(atDepth: depth, increase: increase)
    }

    /// Returns the highest ambient pressure any compartment requires.
    func toleratedPressure(of tissues: Tissues, gradientFactor: GradientFactor) throws(Error) -> Double {
        try Buhlmann.Table.maximumToleratedAmbientPressure(of: tissues, gradientFactor: gradientFactor, callSite)
    }
}
