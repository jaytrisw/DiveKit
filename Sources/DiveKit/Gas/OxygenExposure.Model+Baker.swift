import Foundation
@_spi(Experimental) import DiveKitCore

@_spi(Experimental)
public extension OxygenExposure.Model {
    /// Baker's equations, exact for oxygen pressures that change linearly.
    ///
    /// The equations are from Erik C. Baker, *Oxygen Toxicity Calculations*.
    /// Nothing accumulates at or below 0.5 atmospheres.
    ///
    /// The central nervous system fraction is the time spent at each pressure
    /// divided by the NOAA single-exposure limit there. The limits are the ones for
    /// normal exposures in the *NOAA Diving Manual* (October 1991), Table 15-1.
    /// They follow straight lines between the listed pressures, and Baker's
    /// extrapolation from 0.6 down to 0.5 atmospheres.
    ///
    /// The normal limits end at 1.6 atmospheres, so the fraction is undefined
    /// above that. The same table has exceptional exposure limits up to 2.0
    /// atmospheres, which the manual reserves for lifesaving operations. This
    /// model does not use them.
    ///
    /// In 2025, Hoyt et al. recommended a longer limit at 1.3 atmospheres
    /// (*Diving and Hyperbaric Medicine* 55(3)): 240 minutes of working time,
    /// then 240 minutes of resting decompression. This model does not include
    /// that revision, and keeps the 1991 limit of 180 minutes.
    ///
    /// - Important: Oxygen at 20 ft in salt water is 1.606 atmospheres, just
    ///   past the normal limits, so a stop there is undefined. At 6 m, where
    ///   DiveKit's metric convention gives exactly 1.6, it is covered. To get a
    ///   fraction at 20 ft, supply a different ``centralNervousSystem``.
    ///
    /// ```swift
    /// let exposure = try calculator.oxygenExposure(through: profile, using: .baker)
    /// ```
    ///
    /// - Since: 1.0.0
    static var baker: Self {
        .init(
            toxicityUnits: { accumulated, oxygen, duration in
                accumulated + PressureRamp(oxygen, lasting: duration).toxicityUnits
            },
            centralNervousSystem: { accumulated, oxygen, duration in
                PressureRamp(oxygen, lasting: duration).centralNervousSystem
                    .map { accumulated + $0 }
            })
    }
}

/// The oxygen pressure, in atmospheres, at or below which nothing accumulates.
private let threshold = 0.5

/// The first row is Baker's extrapolation. The others join the points of the
/// normal single-exposure limits in the NOAA Diving Manual (1991), Table 15-1.
private let exposureLimits: [ExposureLimit] = [
    .init(lower: threshold, upper: 0.6, slope: -1800, intercept: 1800),
    .init(lower: 0.6, upper: 0.7, slope: -1500, intercept: 1620),
    .init(lower: 0.7, upper: 0.8, slope: -1200, intercept: 1410),
    .init(lower: 0.8, upper: 0.9, slope: -900, intercept: 1170),
    .init(lower: 0.9, upper: 1.1, slope: -600, intercept: 900),
    .init(lower: 1.1, upper: 1.5, slope: -300, intercept: 570),
    .init(lower: 1.5, upper: 1.6, slope: -750, intercept: 1245)
]

/// An oxygen pressure that changes at a constant rate, or stays the same.
///
/// Exposure depends only on the time spent at each pressure, so a ramp runs
/// from its lower to its higher pressure whichever way the segment does.
private struct PressureRamp {
    /// The lowest pressure, in atmospheres.
    let low: Double

    /// The highest pressure, in atmospheres.
    let high: Double

    /// The time from one to the other, in minutes.
    let duration: Double
}

private extension PressureRamp {
    init(_ oxygen: (from: Double, to: Double), lasting duration: Double) {
        self.init(low: min(oxygen.from, oxygen.to), high: max(oxygen.from, oxygen.to), duration: duration)
    }

    /// Baker's equations 1 and 2.
    var toxicityUnits: Double {
        portion(from: threshold, to: .infinity)
            .map { $0.duration * pow(($0.high - threshold) / threshold, 5.0 / 6.0) * $0.meanToxicityRate } ?? 0
    }

    /// Baker's equations 3 and 4, or `nil` above the normal NOAA limits.
    ///
    /// The tolerance is for rounding in a pressure of exactly 1.6, such as at a
    /// depth calculated as a gas's maximum operating depth.
    var centralNervousSystem: Double? {
        capped(at: 1.6, tolerance: 1e-9)
            .map { ramp in
                exposureLimits
                    .compactMap { limit in
                        ramp.portion(from: limit.lower, to: limit.upper)
                            .map(limit.fraction(usedBy:))
                    }
                    .reduce(0, +)
            }
    }

    /// The mean rate of a ramp above the threshold, relative to the rate at its
    /// highest pressure.
    ///
    /// Equation 2 divides one small difference by another when the pressures are
    /// close. Factoring out the higher pressure leaves (1 − rⁿ) / (1 − r), which
    /// `expm1` and `log1p` evaluate without cancellation.
    private var meanToxicityRate: Double {
        let change = (high - low) / (high - threshold)
        return change > 0 ? -6.0 / 11.0 * expm1(11.0 / 6.0 * log1p(-change)) / change : 1
    }

    /// Returns the part of the ramp above `lower` and up to `upper`, or `nil` if
    /// it spends no time there.
    private func portion(from lower: Double, to upper: Double) -> Self? {
        guard high > low else { return high > lower && high <= upper ? self : nil }
        let start = max(low, lower)
        let end = min(high, upper)
        return end > start ? .init(low: start, high: end, duration: duration * ((end - start) / (high - low))) : nil
    }

    /// Returns the ramp with pressures up to `tolerance` past `maximum` lowered
    /// to it, or `nil` if any are higher.
    private func capped(at maximum: Double, tolerance: Double) -> Self? {
        high <= maximum + tolerance
            ? .init(low: min(low, maximum), high: min(high, maximum), duration: duration)
            : nil
    }
}

/// The exposure limits between two pressures: `slope × pressure + intercept`,
/// in minutes.
private struct ExposureLimit {
    let lower: Double
    let upper: Double
    let slope: Double
    let intercept: Double

    /// Returns the fraction of the limit used by a ramp between `lower` and `upper`.
    func fraction(usedBy ramp: PressureRamp) -> Double {
        // The integral of dt / T(p), with log1p for ranges barely entered.
        let minutes = slope * ramp.low + intercept
        let change = slope * (ramp.high - ramp.low) / minutes
        return ramp.duration / minutes * (change < 0 ? log1p(change) / change : 1)
    }
}
