import Foundation

/// A calculator that performs gas planning and gas consumption calculations.
///
/// Conforming types report invalid domain inputs, blend validation failures,
/// and range violations by throwing ``Error``.
///
/// - Since: 1.0.0
public protocol GasCalculating {
    /// Calculates partial pressure from a gas fractional pressure at depth.
    ///
    /// - Parameters:
    ///   - fractionalPressure: The gas fraction to evaluate.
    ///   - depth: The depth at which to calculate partial pressure.
    /// - Returns: A calculation containing gas partial pressure.
    /// - Throws: ``Error/negative(_:_:)`` if `depth` is negative, or
    ///   ``Error/range(_:_:)`` if `depth` or the absolute pressure is not
    ///   finite, or if the water model's pressure increase is not finite or not
    ///   greater than zero.
    /// - Since: 1.0.0
    func partialPressure<Gas: GasRepresentable>(
        of fractionalPressure: FractionalPressure<Gas>,
        at depth: Depth) throws(Error) -> Calculation<PartialPressure<Gas>>

    /// Calculates the best enriched-air blend for a target oxygen partial pressure.
    ///
    /// - Parameters:
    ///   - depth: The target depth.
    ///   - partialPressure: The target oxygen partial pressure.
    /// - Returns: A calculation containing the resulting validated blend.
    /// - Throws: ``Error/negative(_:_:)`` if `depth` or `partialPressure` is
    ///   negative, or ``Error/range(_:_:)`` if `depth` or `partialPressure` is
    ///   not finite, if `partialPressure` is zero, if the resulting oxygen
    ///   fraction rounds down to zero, or if the water model's pressure
    ///   increase is not finite or not greater than zero.
    /// - Note: When `partialPressure` exceeds the ambient pressure, no mix
    ///   reaches it and the result is pure oxygen.
    /// - Since: 1.0.0
    func bestBlend(
        for depth: Depth,
        partialPressure: PartialPressure<Oxygen>) throws(Error) -> Calculation<Blend<Blended>>

    /// Calculates equivalent air depth for a validated gas blend.
    ///
    /// The depth is negative when the blend has a lower nitrogen partial pressure
    /// at `depth` than air has at the surface.
    ///
    /// - Parameters:
    ///   - depth: The actual depth.
    ///   - blend: The validated blend.
    /// - Returns: A calculation containing equivalent air depth.
    /// - Throws: ``Error/negative(_:_:)`` if `depth` is negative, or
    ///   ``Error/range(_:_:)`` if `depth` or the result is not finite, or if
    ///   the water model's pressure increase is not finite or not greater than zero.
    /// - Since: 1.0.0
    func equivalentAirDepth(
        for depth: Depth,
        with blend: Blend<Blended>) throws(Error) -> Calculation<DecimalResult<Depth>>

    /// Calculates maximum operating depth for a validated gas blend.
    ///
    /// The depth is negative when the blend's oxygen fraction exceeds
    /// `partialPressure`, because the blend exceeds the limit even at the
    /// surface.
    ///
    /// - Parameters:
    ///   - partialPressure: The maximum allowed oxygen partial pressure.
    ///   - blend: The validated blend.
    /// - Returns: A calculation containing maximum operating depth.
    /// - Throws: ``Error/negative(_:_:)`` if `partialPressure` is negative, or
    ///   ``Error/range(_:_:)`` if `partialPressure` or the blend's oxygen
    ///   fraction is zero, if `partialPressure` or the result is not finite, or
    ///   if the water model's pressure increase is not finite or not greater than zero.
    /// - Since: 1.0.0
    func maximumOperatingDepth(
        for partialPressure: PartialPressure<Oxygen>,
        in blend: Blend<Blended>) throws(Error) -> Calculation<DecimalResult<Depth>>

    /// Calculates partial pressure for a gas contained in a validated blend.
    ///
    /// - Parameters:
    ///   - gas: The gas to evaluate.
    ///   - blend: The validated blend.
    ///   - depth: The depth at which to calculate partial pressure.
    /// - Returns: A calculation containing gas partial pressure.
    /// - Throws: ``Error/negative(_:_:)`` if `depth` is negative, or
    ///   ``Error/range(_:_:)`` if `depth` or the absolute pressure is not
    ///   finite, or if the water model's pressure increase is not finite or not
    ///   greater than zero.
    /// - Since: 1.0.0
    func partialPressure<Gas: GasRepresentable>(
        of gas: Gas,
        in blend: Blend<Blended>,
        at depth: Depth) throws(Error) -> Calculation<PartialPressure<Gas>>

    /// Calculates surface air consumption from start and end pressures.
    ///
    /// - Parameters:
    ///   - depth: The depth at which gas was consumed.
    ///   - minutes: The elapsed time.
    ///   - startGas: The starting tank pressure.
    ///   - endGas: The ending tank pressure.
    /// - Returns: A calculation containing the surface air consumption rate.
    /// - Throws: ``Error/negative(_:_:)`` if `depth`, `minutes`, `startGas`,
    ///   `endGas`, or the consumed pressure is negative, or
    ///   ``Error/range(_:_:)`` if `minutes` is zero, if `depth`, `minutes`,
    ///   `startGas`, `endGas`, or the result is not finite, or if the water
    ///   model's pressure increase is not finite or not greater than zero.
    /// - Since: 1.0.0
    func surfaceAirConsumption(
        at depth: Depth,
        for minutes: Minutes,
        start startGas: Pressure,
        end endGas: Pressure) throws(Error) -> Calculation<DecimalResult<Rate<Pressure>>>

    /// Calculates surface air consumption from the pressure consumed.
    ///
    /// Types that also conform to ``ConfigurationProviding`` get a default
    /// implementation from DiveKit.
    ///
    /// - Parameters:
    ///   - depth: The depth at which gas was consumed.
    ///   - minutes: The elapsed time.
    ///   - gasConsumed: The consumed tank pressure.
    /// - Returns: A calculation containing the surface air consumption rate.
    /// - Throws: ``Error/negative(_:_:)`` if `depth`, `minutes`, or
    ///   `gasConsumed` is negative, or ``Error/range(_:_:)`` if `minutes` is
    ///   zero, if `depth`, `minutes`, `gasConsumed`, or the result is not
    ///   finite, or if the water model's pressure increase is not finite or not
    ///   greater than zero.
    /// - Since: 1.0.0
    func surfaceAirConsumption(
        at depth: Depth,
        for minutes: Minutes,
        consuming gasConsumed: Pressure) throws(Error) -> Calculation<DecimalResult<Rate<Pressure>>>

    /// Calculates respiratory minute volume from gas consumed and tank size.
    ///
    /// - Parameters:
    ///   - depth: The depth at which gas was consumed.
    ///   - minutes: The elapsed time.
    ///   - gasConsumed: The consumed tank pressure.
    ///   - tank: The tank used for the dive.
    /// - Returns: A calculation containing respiratory minute volume.
    /// - Throws: ``Error/tank(_:_:)`` if the tank volume is negative or its
    ///   rated pressure is not positive, ``Error/negative(_:_:)`` if `depth`,
    ///   `minutes`, or `gasConsumed` is negative, or ``Error/range(_:_:)`` if
    ///   `minutes` is zero, if `depth`, `minutes`, `gasConsumed`, the tank
    ///   volume, its rated pressure, or the result is not finite, or if
    ///   the water model's pressure increase is not finite or not greater than zero.
    /// - Note: Gas is treated as ideal, with no compressibility factor. The
    ///   volume from a liter tank is at 1 bar, which is about 1.3% more than at
    ///   one atmosphere.
    /// - Since: 1.0.0
    func respiratoryMinuteVolume(
        at depth: Depth,
        for minutes: Minutes,
        consuming gasConsumed: Pressure,
        with tank: Tank) throws(Error) -> Calculation<DecimalResult<Rate<Volume>>>
}
