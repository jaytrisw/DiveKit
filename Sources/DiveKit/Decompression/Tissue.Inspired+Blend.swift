import Foundation
import DiveKitCore
import DiveKitInternal

@_spi(Experimental)
public extension Tissue {
    /// Bühlmann's alveolar water vapor pressure, 0.0627 bar, in atmospheres.
    ///
    /// Water vapor in the lungs displaces part of each breath, so the inspired
    /// pressure of a gas is `(P_amb − P_wv) · f`. Other models use other values,
    /// such as Schreiner's 0.0493 bar or the U.S. Navy's 0.0567 bar; pass a
    /// custom value, in atmospheres, where a parameter takes one. All three
    /// values are from Erik Baker's *Introductory Deco Lessons*, page 11.
    ///
    /// - Since: 1.0.0
    static var alveolarWaterVapor: Pressure {
        .init(0.0627 / Pressure.Unit.atmospheres.coefficient)
    }
}

@_spi(Experimental)
public extension Tissue.Inspired {
    /// Creates the constant inspired pressure of a gas breathed from a blend at a depth.
    ///
    /// The inspired pressure is `(P_amb − P_wv) · f`, where `P_amb` is the
    /// ambient pressure at `depth` with the surface at one atmosphere, `P_wv` is
    /// `waterVapor`, and `f` is the gas's fraction in `blend`. `P_amb − P_wv`
    /// is clamped at `0`. A gas the blend does not contain has an inspired
    /// pressure of `0`.
    ///
    /// - Parameters:
    ///   - gas: The inspired gas.
    ///   - blend: The breathing gas.
    ///   - depth: The depth, in the configured units.
    ///   - waterVapor: The alveolar water vapor pressure in atmospheres.
    ///     Defaults to ``Tissue/alveolarWaterVapor``.
    ///   - configuration: The units and water used to convert depth to pressure.
    /// - Throws: `Error.negative` if `depth` or `waterVapor` is negative;
    ///   `Error.range` if either is not finite, if the configured water's
    ///   depth per atmosphere is not finite or not greater than `0`, or if the
    ///   ambient pressure at `depth` is not finite.
    ///
    /// ```swift
    /// let nitrogen = try Tissue.Inspired(
    ///     of: .nitrogen,
    ///     breathing: .air,
    ///     at: Depth(30),
    ///     configuration: Configuration(units: .metric, water: .salt))
    /// ```
    ///
    /// - Since: 1.0.0
    init(
        of gas: Gas,
        breathing blend: Blend<Blended>,
        at depth: Depth,
        waterVapor: Pressure = Tissue.alveolarWaterVapor,
        configuration: Configuration) throws(Error) {
            try self.init(
                of: gas,
                breathing: blend,
                from: depth,
                to: depth,
                waterVapor: waterVapor,
                configuration: configuration,
                .from(Self.self))
        }

    /// Creates the inspired pressure of a gas breathed from a blend over a linear
    /// depth change.
    ///
    /// The start and end pressures are calculated as for
    /// ``init(of:breathing:at:waterVapor:configuration:)``.
    ///
    /// - Parameters:
    ///   - gas: The inspired gas.
    ///   - blend: The breathing gas.
    ///   - start: The depth at the start of the segment, in the configured units.
    ///   - end: The depth at the end of the segment, in the configured units.
    ///   - waterVapor: The alveolar water vapor pressure in atmospheres.
    ///     Defaults to ``Tissue/alveolarWaterVapor``.
    ///   - configuration: The units and water used to convert depth to pressure.
    /// - Throws: `Error.negative` if either depth or `waterVapor` is negative;
    ///   `Error.range` if any of them is not finite, if the configured water's
    ///   depth per atmosphere is not finite or not greater than `0`, or if the
    ///   ambient pressure at either depth is not finite.
    ///
    /// ```swift
    /// let descent = try Tissue.Inspired(
    ///     of: .nitrogen,
    ///     breathing: .air,
    ///     from: Depth(0),
    ///     to: Depth(30),
    ///     configuration: Configuration(units: .metric, water: .salt))
    /// ```
    ///
    /// - Since: 1.0.0
    init(
        of gas: Gas,
        breathing blend: Blend<Blended>,
        from start: Depth,
        to end: Depth,
        waterVapor: Pressure = Tissue.alveolarWaterVapor,
        configuration: Configuration) throws(Error) {
            try self.init(
                of: gas,
                breathing: blend,
                from: start,
                to: end,
                waterVapor: waterVapor,
                configuration: configuration,
                .from(Self.self))
        }
}

extension Tissue.Inspired {
    /// Creates the inspired pressure of a gas breathed from a blend, reporting
    /// errors at `callSite`.
    init(
        of gas: Gas,
        breathing blend: Blend<Blended>,
        from start: Depth,
        to end: Depth,
        waterVapor: Pressure,
        configuration: Configuration,
        _ callSite: CallSite) throws(Error) {
            let waterVapor = try Tissue.validatedWaterVapor(waterVapor, callSite)
            let increase = try configuration.pressureIncrease(callSite)
            let breathed = try Tissue.breathedPressures(from: start, to: end, waterVapor: waterVapor, increase: increase, callSite)
            let fraction = try blend.fractionalPressure(of: gas).value
            try self.init(
                of: gas,
                from: .init(breathed.from * fraction),
                to: .init(breathed.to * fraction))
        }
}

extension Tissue {
    /// Validates `waterVapor` and returns its value in atmospheres.
    static func validatedWaterVapor(
        _ waterVapor: Pressure,
        _ callSite: CallSite) throws(Error) -> Double {
            try waterVapor
                .validatedFiniteNonNegative(callSite)
                .value
        }

    /// Returns the ambient pressure at a depth less validated water vapor, in
    /// atmospheres, clamped at `0`.
    static func breathedPressure(
        at depth: Depth,
        waterVapor: Double,
        increase: Double,
        _ callSite: CallSite) throws(Error) -> Double {
            try depth
                .validatedFiniteNonNegative(callSite)
                .map { Surface.ambientPressure(atDepth: $0.value, increase: increase) }
                .validatedFinite(callSite)
                .map { Swift.max($0 - waterVapor, .zero) }
        }

    /// Returns the breathed pressures at the start and end of a segment, in atmospheres.
    ///
    /// Every loading path uses this, so a segment's pressures are computed the
    /// same way wherever it is loaded.
    static func breathedPressures(
        from start: Depth,
        to end: Depth,
        waterVapor: Double,
        increase: Double,
        _ callSite: CallSite) throws(Error) -> (from: Double, to: Double) {
            try breathedPressure(at: start, waterVapor: waterVapor, increase: increase, callSite)
                .with { (startPressure: Double) throws(Error) in
                    end == start
                        ? startPressure
                        : try breathedPressure(at: end, waterVapor: waterVapor, increase: increase, callSite)
                }
                .map { (from: $0.first, to: $0.second) }
        }

    /// Returns the ambient pressure at a depth less water vapor, in atmospheres,
    /// clamped at `0`.
    static func breathedPressure(
        at depth: Depth,
        waterVapor: Pressure,
        configuration: Configuration,
        _ callSite: CallSite) throws(Error) -> Double {
            let waterVapor = try validatedWaterVapor(waterVapor, callSite)
            let increase = try configuration.pressureIncrease(callSite)
            return try breathedPressure(at: depth, waterVapor: waterVapor, increase: increase, callSite)
        }
}
