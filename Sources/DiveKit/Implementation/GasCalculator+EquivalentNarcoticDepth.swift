import Foundation
import DiveKitCore
import DiveKitInternal

public extension GasCalculator {
    /// Calculates the equivalent narcotic depth (END).
    ///
    /// Each gas contributes its fraction weighted by its narcotic potency,
    /// relative to nitrogen. The result is the depth at which `Blend.air`, under
    /// the same potencies, is equally narcotic, so the END of air always equals
    /// the actual depth.
    ///
    /// The depth is negative when the blend is less narcotic at `depth` than air
    /// is at the surface. For example, Tx 18/45 at 10 m gives about -0.6 m in
    /// metric salt water. Check the sign before presenting the result as a depth.
    ///
    /// Oxygen is not narcotic by default. To treat it as narcotic, as many
    /// agencies do, pass `.narcotic(.oxygen)`. Treatments apply to this
    /// calculation only; if a gas is treated more than once, the last treatment
    /// wins.
    ///
    /// - Parameters:
    ///   - depth: The actual depth.
    ///   - blend: The gas mixture.
    ///   - overrides: Narcotic potencies that replace each gas's own potency.
    /// - Returns: A calculation containing the equivalent narcotic depth.
    /// - Throws: `Error.negative` if `depth` is negative, or `Error.range` if
    ///   `depth` is not finite, if a potency is negative or not finite, if air
    ///   is not narcotic under the given treatments, if the result is not
    ///   finite, or if the water model's pressure increase is not finite or not
    ///   greater than zero.
    ///
    /// ```swift
    /// let end = try calculator.equivalentNarcoticDepth(
    ///     for: 60,
    ///     with: .trimix(oxygen: 0.18, helium: 0.45),
    ///     treating: .narcotic(.oxygen))
    /// ```
    ///
    /// - Since: 1.0.0
    @_spi(Experimental)
    func equivalentNarcoticDepth(
        for depth: Depth,
        with blend: Blend<Blended>,
        treating overrides: NarcoticTreatment...) throws(DiveKit.Error) -> Calculation<DecimalResult<Depth>> {
            let callSite: CallSite = .from(self)
            return try Log.standard.calculation(callSite, configuration, [depth, blend, overrides]) { () throws(DiveKit.Error) in
                try equivalentNarcoticDepth(for: depth, with: blend, treating: overrides, callSite)
            }
        }

    /// Calculates the equivalent narcotic depth (END) for an unblended gas mixture.
    ///
    /// The depth is negative when the blend is less narcotic at `depth` than air
    /// is at the surface. For example, Tx 18/45 at 10 m gives about -0.6 m in
    /// metric salt water. Check the sign before presenting the result as a depth.
    ///
    /// - Parameters:
    ///   - depth: The actual depth.
    ///   - blend: The unblended gas mixture.
    ///   - overrides: Narcotic potencies that replace each gas's own potency.
    /// - Returns: A calculation containing the equivalent narcotic depth.
    /// - Throws: `Error.blend` if the blend cannot be normalized,
    ///   `Error.negative` if `depth` is negative, or `Error.range` if `depth`
    ///   is not finite, if a potency is negative or not finite, if air is not
    ///   narcotic under the given treatments, if the result is not finite, or
    ///   if the water model's pressure increase is not finite or not greater
    ///   than zero.
    ///
    /// ```swift
    /// let end = try calculator.equivalentNarcoticDepth(
    ///     for: 60,
    ///     with: blend)
    /// ```
    ///
    /// - Since: 1.0.0
    @_spi(Experimental)
    func equivalentNarcoticDepth(
        for depth: Depth,
        with blend: Blend<Unblended>,
        treating overrides: NarcoticTreatment...) throws(DiveKit.Error) -> Calculation<DecimalResult<Depth>> {
            let callSite: CallSite = .from(self)
            return try Log.standard.calculation(callSite, configuration, [depth, blend, overrides]) { () throws(DiveKit.Error) in
                try blend.blend(callSite)
                    .map { (blended: Blend<Blended>) throws(DiveKit.Error) in
                        try equivalentNarcoticDepth(for: depth, with: blended, treating: overrides, callSite)
                    }
            }
        }
}

private extension GasCalculator {
    func equivalentNarcoticDepth(
        for depth: Depth,
        with blend: Blend<Blended>,
        treating overrides: [NarcoticTreatment],
        _ callSite: CallSite) throws(DiveKit.Error) -> Calculation<DecimalResult<Depth>> {
            let increase = try configuration.pressureIncrease(callSite)
            return try depth
                .validatedFiniteNonNegative(callSite)
                .map { $0.value + increase }
                .with { () throws(DiveKit.Error) in
                    let potencies = Dictionary(try overrides.map { (override: NarcoticTreatment) throws(DiveKit.Error) in
                        (override.gas, try validated(override.potency, callSite))
                    }) { _, last in last }
                    let air = try narcoticLoad(of: .air, potencies, callSite)
                        .validate(using: .greater(than: 0)) { .range(.lowerBound($0, 0), callSite) }
                    return try narcoticLoad(of: blend, potencies, callSite) / air
                }
                .map { $0.first * $0.second }
                .validatedFinite(callSite)
                .map { $0 - increase }
                .map { .decimal($0, unit: \.depth, from: configuration) }
        }

    /// Returns the sum of each gas's fraction times its narcotic potency.
    ///
    /// Gases are validated in type name order and their products are added
    /// smallest first, because dictionary order changes with each process launch.
    func narcoticLoad(
        of blend: Blend<Blended>,
        _ potencies: [AnyGas: NarcoticPotency],
        _ callSite: CallSite) throws(DiveKit.Error) -> Double {
            try blend.components()
                .sorted { AnyGas($0).qualifiedTypeName < AnyGas($1).qualifiedTypeName }
                .map { (gas: any GasRepresentable) throws(DiveKit.Error) in
                    try validated(potencies[.init(gas)] ?? gas.narcoticPotency, callSite).value * blend.fractionalPressure(of: gas)
                }
                .sorted()
                .reduce(.zero, +)
        }

    func validated(_ potency: NarcoticPotency, _ callSite: CallSite) throws(DiveKit.Error) -> NarcoticPotency {
        switch potency {
            case .none:
                return potency
            case let .relative(value):
                try value
                    .validatedFinite(callSite)
                    .validate(using: .greaterThanOrEqual(to: 0)) { .range(.lowerBound($0, 0), callSite) }
                return potency
        }
    }
}
