import Foundation
import DiveKitCore
import DiveKitInternal

@_spi(Experimental)
public extension Buhlmann.Table {
    /// Returns an ascent to the surface with decompression stops and gas switches.
    ///
    /// Depths are in the configured units. Tissues tolerate a depth if the
    /// highest tolerated ambient pressure of any compartment, calculated as for
    /// ``ceiling(of:gradientFactor:configuration:)``, is at most the ambient
    /// pressure at that depth. Stops are at `ascent.lastStop` and at every whole
    /// number of `ascent.stopInterval` below it.
    ///
    /// If a single ascent on the starting gas reaches the surface with the
    /// compartments tolerating it at the high gradient factor, that ascent is the
    /// whole schedule, and no gas is switched. A `depth` of `0` gives an empty
    /// schedule.
    ///
    /// Otherwise, the ascent goes to the shallowest stop the compartments tolerate
    /// at the low gradient factor, and on to a shallower one if they tolerate it
    /// on arrival. Where this ends is the first stop. It is never shallower than
    /// the last stop, where the diver stops for at least one minute even if the
    /// compartments already tolerate the surface. If the diver cannot leave
    /// `depth`, or starts shallower than the last stop, the first stop is at
    /// `depth`, the only stop that can be off the stop grid.
    ///
    /// Each stop lasts the fewest whole minutes, at least one, after which the
    /// compartments tolerate the next stop, or the surface after the last one.
    /// Loading during the ascent to the next stop is not considered. The gradient
    /// factor changes linearly with depth, from the low one at the first stop to
    /// the high one at the surface, and the one at the next stop's depth applies.
    ///
    /// If any switch depths are at or deeper than `depth`, the gas with the
    /// shallowest of them is breathed from the start instead of `blend`, even if
    /// that switch depth is shallower than the last stop, and the others are never
    /// used. A gas whose switch depth is shallower than both `depth` and the last
    /// stop is never used either.
    ///
    /// Before the first stop, a gas is switched to at its exact switch depth, even
    /// between stops. The ascent goes no shallower than the stop at or below that
    /// depth without trying the switch, whatever the ceiling is there. It then
    /// continues to the stop at or above the switch depth, also switching to any
    /// gas whose switch depth it passes. If the compartments do not tolerate that
    /// stop at the low gradient factor, all of these switches are undone, and the
    /// first stop is the depth the diver held before them.
    ///
    /// From the first stop on, gas is switched only on arrival at a stop. Each
    /// stop, and the ascent from it, is breathed on the gas with the shallowest
    /// switch depth that is at or deeper than the stop, or on the starting gas if
    /// there is none. With stops every 3 m, a gas with a switch depth of 22 m is
    /// breathed from the 21 m stop on.
    ///
    /// Inspired pressures are calculated as for
    /// ``Tissue/Inspired/init(of:breathing:from:to:waterVapor:configuration:)``.
    /// Each ascent between two depths where the schedule checks the compartments
    /// or switches gas is one loading step, and so is each stop, whatever its
    /// length. Switching gas takes no time. A tracked gas that a blend does not
    /// contain has an inspired pressure of `0`. Inert gases in a blend that a
    /// compartment does not track are ignored without being reported, unlike
    /// ``Tissue/Compartment/loaded(for:inspired:using:)``.
    ///
    /// The segments are continuous, from `depth` to `0`. A stop is a segment with
    /// equal start and end depths. Ascents that follow each other on equal blends
    /// are one segment. The order of `compartments` does not change the schedule.
    ///
    /// - Parameters:
    ///   - compartments: The compartments at the end of the bottom phase, in any
    ///     order.
    ///   - depth: The depth at the start of the ascent.
    ///   - blend: The gas breathed at the start of the ascent.
    ///   - switches: The gases to switch to, keyed by switch depth. Defaults to
    ///     none.
    ///   - gradientFactors: The low and high gradient factors. Defaults to
    ///     ``/DiveKitCore/GradientFactors/full``.
    ///   - ascent: The ascent rate and stop depths, in the configured units.
    ///   - waterVapor: The alveolar water vapor pressure in atmospheres.
    ///     Defaults to ``Tissue/alveolarWaterVapor``.
    ///   - configuration: The units and water used to convert depth to pressure.
    ///   - model: The loading equation. Defaults to ``Tissue/Loading/schreiner``.
    /// - Returns: A calculation containing the schedule.
    /// - Throws: `Error.negative` if `depth`, a switch depth, or `waterVapor` is
    ///   negative; `Error.range` if any of them or the ambient pressure at one of
    ///   the depths is not finite, even for a gas that is not used, if the
    ///   configured water's depth per atmosphere is not finite or not greater than
    ///   `0`, if a tolerated pressure or the duration of an ascent is not finite, or
    ///   if the stops would take more than 999 minutes in total, not counting
    ///   ascents; `Error.gas` if no single row covers every gas a compartment
    ///   tracks, as for ``ceiling(of:gradientFactor:configuration:)``; or the errors
    ///   of ``Tissue/Compartment/loaded(for:inspired:using:)`` if `model` returns an
    ///   invalid tension.
    ///
    /// ```swift
    /// let schedule = try Buhlmann.Table.zhl16c.schedule(
    ///     of: compartments,
    ///     from: Depth(40),
    ///     breathing: .air,
    ///     switches: [Depth(21): try .enrichedAir(0.5)],
    ///     gradientFactors: try GradientFactors(
    ///         low: try GradientFactor(0.3),
    ///         high: try GradientFactor(0.85)),
    ///     ascent: try AscentProfile(
    ///         rate: Rate<Depth>(9),
    ///         stopInterval: Depth(3),
    ///         lastStop: Depth(3)),
    ///     configuration: Configuration(units: .metric, water: .salt))
    /// ```
    ///
    /// - Warning: See ``Buhlmann`` before relying on this model.
    ///
    /// - Important: Compartments are checked only before each ascent and at the end
    ///   of each whole minute of a stop. A ceiling that forms and clears between two
    ///   checks, as can happen when gases load in opposite directions after a
    ///   switch, is not detected. The surface is fixed at one atmosphere, and
    ///   altitude is not modeled.
    ///
    /// - Since: 1.0.0
    func schedule(
        of compartments: [Tissue.Compartment],
        from depth: Depth,
        breathing blend: Blend<Blended>,
        switches: [Depth: Blend<Blended>] = [:],
        gradientFactors: GradientFactors = .full,
        ascent: AscentProfile,
        waterVapor: Pressure = Tissue.alveolarWaterVapor,
        configuration: Configuration,
        using model: Tissue.Loading = .schreiner) throws(Error) -> Calculation<DecompressionSchedule> {
            try schedule(
                of: compartments,
                from: depth,
                breathing: blend,
                switches: switches,
                gradientFactors: gradientFactors,
                ascent: ascent,
                waterVapor: waterVapor,
                configuration: configuration,
                using: model,
                .from(Self.self)).schedule
        }
}

extension Buhlmann.Table {
    /// Returns an ascent to the surface with decompression stops and gas switches,
    /// and the switches that were undone, reporting errors at `callSite`.
    func schedule(
        of compartments: [Tissue.Compartment],
        from depth: Depth,
        breathing blend: Blend<Blended>,
        switches: [Depth: Blend<Blended>] = [:],
        gradientFactors: GradientFactors = .full,
        ascent: AscentProfile,
        waterVapor: Pressure = Tissue.alveolarWaterVapor,
        configuration: Configuration,
        using model: Tissue.Loading = .schreiner,
        _ callSite: CallSite) throws(Error) -> (schedule: Calculation<DecompressionSchedule>, undone: [Buhlmann.Ascent.GasSwitch]) {
            let waterVapor = try Tissue.validatedWaterVapor(waterVapor, callSite)
            let increase = try configuration.pressureIncrease(callSite)
            // Unlike `>`, the total order also places NaN, so the error reported for several
            // invalid depths does not depend on the dictionary's order.
            let gases = switches
                .map { Buhlmann.Ascent.GasSwitch(depth: $0.key.value, blend: $0.value) }
                .sorted { !$0.depth.isTotallyOrdered(belowOrEqualTo: $1.depth) }
            for depth in [depth.value] + gases.map(\.depth) {
                _ = try Tissue.breathedPressure(at: .init(depth), waterVapor: waterVapor, increase: increase, callSite)
            }
            let tissues = try compartments.map { (compartment: Tissue.Compartment) throws(Error) in
                try matchedGases(of: compartment, callSite)
            }
            let planner = Buhlmann.Ascent(
                startingGas: gases.last { $0.depth >= depth.value }?.blend ?? blend,
                switches: gases.filter { $0.depth < depth.value && $0.depth >= ascent.lastStop.value },
                grid: .init(ascent),
                rate: ascent.rate.value,
                gradientFactors: gradientFactors,
                waterVapor: waterVapor,
                increase: increase,
                model: model,
                callSite: callSite)
            let diver = try planner.surfaced(from: depth.value, tissues: tissues)
            return (.init(result: .init(segments: diver.segments), configuration: configuration), diver.undone)
        }
}
