import Foundation
@_spi(Experimental) import DiveKitCore
import DiveKitInternal

@_spi(Experimental)
public extension GasCalculator {
    /// Calculates the oxygen exposure of one dive.
    ///
    /// The oxygen pressure is the blend's oxygen fraction multiplied by the
    /// ambient pressure. Water vapor is not subtracted, because exposure limits
    /// are stated for the dry inspired pressure.
    ///
    /// The exposure starts at zero. It does not include earlier dives, recovery
    /// at the surface, or daily limits. Segments are not required to connect,
    /// and those with a duration of `0` are skipped.
    ///
    /// When the model does not cover an oxygen pressure in the profile, the
    /// central nervous system exposure is
    /// ``/DiveKitCore/OxygenExposure/CentralNervousSystem/undefined(_:)``. The
    /// oxygen toxicity units still cover the whole profile.
    ///
    /// - Parameters:
    ///   - profile: The segments of the dive, in order.
    ///   - model: The equations that accumulate exposure. Defaults to
    ///     ``DiveKitCore/OxygenExposure/Model/baker``.
    /// - Returns: A calculation containing the exposure, which is zero for an
    ///   empty profile.
    /// - Throws: `Error.range` if the water model's pressure increase is not
    ///   finite or not greater than zero, if an ambient pressure is not finite,
    ///   or if `model` returns a total that is negative or not finite.
    ///
    /// ```swift
    /// let nitrox = try Blend.enrichedAir(0.32)
    /// let exposure = try calculator.oxygenExposure(through: [
    ///     try DiveSegment(start: 0, end: 30, duration: 2, blend: nitrox),
    ///     try DiveSegment(start: 30, end: 30, duration: 25, blend: nitrox),
    ///     try DiveSegment(start: 30, end: 0, duration: 4, blend: nitrox)
    /// ])
    /// ```
    ///
    /// - Warning: A central nervous system fraction below `1` does not mean an
    ///   exposure is safe.
    ///
    /// - Since: 1.0.0
    func oxygenExposure(
        through profile: [DiveSegment],
        using model: OxygenExposure.Model = .baker) throws(DiveKit.Error) -> Calculation<OxygenExposure> {
            let callSite: CallSite = .from(self)
            let increase = try configuration.pressureIncrease(callSite)
            return try profile
                .filter { $0.duration.value > 0 }
                .accumulate(from: OxygenExposure(toxicityUnits: 0, centralNervousSystem: .fraction(0))) { exposure, segment throws(DiveKit.Error) in
                    try oxygenPressures(in: segment, increase: increase, callSite)
                        .map { (oxygen: Tuple<Double, Double>) throws(DiveKit.Error) in
                            try exposure.adding(segment, at: (oxygen.first, oxygen.second), using: model, callSite)
                        }
                }
                .map { .init(result: $0, configuration: configuration) }
        }
}

private extension GasCalculator {
    /// Returns the oxygen pressures at the start and end of a segment, in atmospheres.
    func oxygenPressures(
        in segment: DiveSegment,
        increase: Double,
        _ callSite: CallSite) throws(DiveKit.Error) -> Tuple<Double, Double> {
            try segment.blend.fractionalPressure(of: .oxygen).value
                .with { (_: Double) throws(DiveKit.Error) in
                    try Tissue.breathedPressures(
                        from: segment.start,
                        to: segment.end,
                        waterVapor: .zero,
                        increase: increase,
                        callSite)
                }
                .map { .init(first: $0.second.from * $0.first, second: $0.second.to * $0.first) }
        }
}

private extension OxygenExposure {
    /// Returns the exposure after a segment breathed at the given oxygen pressures.
    func adding(
        _ segment: DiveSegment,
        at oxygen: (from: Double, to: Double),
        using model: Model,
        _ callSite: CallSite) throws(DiveKit.Error) -> Self {
            .init(
                toxicityUnits: try model
                    .toxicityUnits(toxicityUnits, oxygen, segment.duration.value)
                    .validatedTotal(callSite),
                centralNervousSystem: try centralNervousSystem
                    .adding(segment, at: oxygen, using: model, callSite))
        }
}

private extension OxygenExposure.CentralNervousSystem {
    /// Returns the exposure after a segment. Once undefined, it stays undefined.
    func adding(
        _ segment: DiveSegment,
        at oxygen: (from: Double, to: Double),
        using model: OxygenExposure.Model,
        _ callSite: CallSite) throws(DiveKit.Error) -> Self {
            guard case let .fraction(accumulated) = self else { return self }
            return try model
                .centralNervousSystem(accumulated, oxygen, segment.duration.value)
                .map { (total: Double) throws(DiveKit.Error) in
                    .fraction(try total.validatedTotal(callSite))
                } ?? .undefined(segment)
        }
}

private extension Double {
    /// Returns a total from a model if it is finite and not negative.
    func validatedTotal(_ callSite: CallSite) throws(DiveKit.Error) -> Self {
        try validatedFinite(callSite)
            .validate(using: .greaterThanOrEqual(to: 0)) { .range(.lowerBound($0, 0), callSite) }
    }
}

private extension Sequence {
    /// Combines the elements in order. Unlike `reduce`, it keeps the typed error.
    func accumulate<Result>(
        from initial: Result,
        _ next: (Result, Element) throws(DiveKit.Error) -> Result) throws(DiveKit.Error) -> Result {
            var result = initial
            for element in self {
                result = try next(result, element)
            }
            return result
        }
}
