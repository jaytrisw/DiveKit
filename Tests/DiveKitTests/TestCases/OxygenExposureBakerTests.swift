import Foundation
import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

/// Baker's equations on their own, without a calculator.
///
/// The limits are the normal single-exposure limits in the NOAA Diving Manual
/// (October 1991), Table 15-1.
/// Changing pressures are checked against numerical integration of that table
/// and of the constant-pressure OTU equation, not against the closed forms.
@Suite("Baker oxygen exposure model", .tags(.technicalDiving, .oxygenExposure))
struct OxygenExposureBakerTests {
    typealias Pressures = (from: Double, to: Double)

    /// Pressure in atmospheres and limit in minutes. The point at 0.5 is
    /// Baker's extrapolation.
    static let table: [(pressure: Double, minutes: Double)] = [
        (0.5, 900), (0.6, 720), (0.7, 570), (0.8, 450), (0.9, 360), (1.0, 300), (1.1, 240),
        (1.2, 210), (1.3, 180), (1.4, 150), (1.5, 120), (1.6, 45)
    ]

    static let ramps: [Pressures] = [
        (0.21, 1.6), (0.32, 1.4836), (0.5, 0.6), (0.4, 0.55), (0.55, 0.58), (0.6, 0.7),
        (0.95, 1.05), (1.05, 1.15), (1.3, 1.3001), (1.45, 1.55), (0.7, 1.5)
    ]

    @Test(arguments: table.dropFirst())
    func breathingForTheLimitGivesOne(point: (pressure: Double, minutes: Double)) async throws {
        try await given {
            OxygenExposure.Model.baker
        } when: { model in
            model.centralNervousSystem(0, (point.pressure, point.pressure), point.minutes)
        } then: { _, fraction in
            try #expect(#require(fraction).isApproximately(1))
        }
    }

    @Test
    func oneMinuteAtOneAtmosphereIsOneUnit() async throws {
        await given {
            OxygenExposure.Model.baker
        } when: { model in
            model.toxicityUnits(0, (1, 1), 1)
        } then: { _, units in
            #expect(units.isApproximately(1))
        }
    }

    @Test(arguments: [(0.0, 0.0), (0.21, 0.21), (0.5, 0.5), (0.1, 0.5), (0.5, 0.21)])
    func nothingAccumulatesAtOrBelowTheThreshold(oxygen: (Double, Double)) async throws {
        await given {
            OxygenExposure.Model.baker
        } when: { model in
            (units: model.toxicityUnits(2, (oxygen.0, oxygen.1), 60),
             fraction: model.centralNervousSystem(0.25, (oxygen.0, oxygen.1), 60))
        } then: { _, result in
            #expect(result.units == 2)
            #expect(result.fraction == 0.25)
        }
    }

    /// Midpoint rule with 20,000 steps, to 2e-5 OTU and a fraction of 1e-6.
    @Test(arguments: ramps)
    func changingPressureMatchesNumericalIntegration(oxygen: Pressures) async throws {
        try await given {
            let steps = 20_000
            let duration = 30.0
            let pressures = (0..<steps)
                .map { (Double($0) + 0.5) / Double(steps) }
                .map { oxygen.from + (oxygen.to - oxygen.from) * $0 }
                .filter { $0 > 0.5 }
            let units = pressures
                .map { pow(($0 - 0.5) / 0.5, 5.0 / 6.0) }
                .reduce(0, +)
            let fraction = pressures
                .map { 1 / Self.limit(at: $0) }
                .reduce(0, +)
            return (units: units * duration / Double(steps), fraction: fraction * duration / Double(steps), duration: duration)
        } when: { expected in
            (units: OxygenExposure.Model.baker.toxicityUnits(0, oxygen, expected.duration),
             fraction: OxygenExposure.Model.baker.centralNervousSystem(0, oxygen, expected.duration))
        } then: { expected, result in
            #expect(abs(result.units - expected.units) <= 2e-5)
            try #expect(#require(result.fraction).isApproximately(expected.fraction, with: .loose))
        }
    }

    @Test(arguments: ramps)
    func splittingASegmentDoesNotChangeTheTotals(oxygen: Pressures) async throws {
        try await given {
            OxygenExposure.Model.baker
        } when: { model in
            let middle = oxygen.from + (oxygen.to - oxygen.from) * 0.3
            let units = model.toxicityUnits(model.toxicityUnits(0, (oxygen.from, middle), 9), (middle, oxygen.to), 21)
            let first = try #require(model.centralNervousSystem(0, (oxygen.from, middle), 9))
            return (units: units, fraction: try #require(model.centralNervousSystem(first, (middle, oxygen.to), 21)))
        } then: { model, split in
            #expect(split.units.isApproximately(model.toxicityUnits(0, oxygen, 30), with: .loose))
            try #expect(split.fraction.isApproximately(#require(model.centralNervousSystem(0, oxygen, 30)), with: .loose))
        }
    }

    @Test(arguments: ramps)
    func ascentAndDescentGiveTheSameTotals(oxygen: Pressures) async throws {
        await given {
            OxygenExposure.Model.baker
        } when: { model in
            (units: model.toxicityUnits(0, (oxygen.to, oxygen.from), 30),
             fraction: model.centralNervousSystem(0, (oxygen.to, oxygen.from), 30))
        } then: { model, reversed in
            #expect(reversed.units == model.toxicityUnits(0, oxygen, 30))
            #expect(reversed.fraction == model.centralNervousSystem(0, oxygen, 30))
        }
    }

    /// The printed form of equation 2 is off by a few percent at a difference of 1e-15.
    @Test(arguments: [1e-15, 1e-12, 1e-9])
    func nearlyConstantPressureMatchesConstantPressure(difference: Double) async throws {
        try await given {
            OxygenExposure.Model.baker
        } when: { model in
            (units: model.toxicityUnits(0, (1.3, 1.3 + difference), 60),
             fraction: model.centralNervousSystem(0, (1.3, 1.3 + difference), 60))
        } then: { model, result in
            #expect(result.units.isApproximately(model.toxicityUnits(0, (1.3, 1.3), 60), with: .loose))
            let constant = try #require(model.centralNervousSystem(0, (1.3, 1.3), 60))
            try #expect(#require(result.fraction).isApproximately(constant, with: .loose))
        }
    }

    @Test
    func theTableEndsAtOnePointSix() async throws {
        await given {
            OxygenExposure.Model.baker
        } when: { model in
            (rounded: model.centralNervousSystem(0, (1.6.nextUp, 1.6.nextUp), 45),
             above: model.centralNervousSystem(0, (1.601, 1.601), 45),
             crossing: model.centralNervousSystem(0, (1.0, 1.601), 45))
        } then: { _, result in
            #expect(result.rounded?.isApproximately(1) == true)
            #expect(result.above == nil)
            #expect(result.crossing == nil)
        }
    }

    /// Linear interpolation between the points of `table`.
    private static func limit(at pressure: Double) -> Double {
        zip(table, table.dropFirst())
            .first { _, upper in pressure <= upper.pressure }
            .map { lower, upper in
                let progress = (pressure - lower.pressure) / (upper.pressure - lower.pressure)
                return lower.minutes + (upper.minutes - lower.minutes) * progress
            } ?? .nan
    }
}
