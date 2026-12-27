import Foundation
import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Gas calculator oxygen exposure", .tags(.technicalDiving, .gasCalculator, .oxygenExposure))
struct GasCalculatorOxygenExposureTests {
    static let callSite: CallSite = "GasCalculator.oxygenExposure(through:using:)"

    // MARK: Baker's worked examples

    /// Erik C. Baker, Oxygen Toxicity Calculations, OTU example: EAN32 in salt
    /// water, 0 to 120 ft in 3 min, 22 min at 120 ft, and 30 min to the surface.
    ///
    /// The expected values come from his equations 1 and 2, to 0.002 OTU.
    @Test(.tags(.imperial, .saltWater), arguments: zip(0..<3, [2.431, 38.664, 24.309]))
    func matchesBakerToxicityUnitsForEachSegment(index: Int, expected: Double) async throws {
        try await given {
            (calculator: GasCalculator(.imperial, water: .salt), segment: try Self.bakerProfile()[index])
        } when: { input in
            try input.calculator.oxygenExposure(through: [input.segment]).result.toxicityUnits
        } then: { _, units in
            #expect(abs(units - expected) <= 0.002)
        }
    }

    /// Baker's CNS example for the same dive, corrected.
    ///
    /// The paper prints 0.0090, 0.1761, and 0.0895, for a total of 0.2746. Its
    /// program integrates the 0.5–0.6 range over the whole segment when a
    /// segment crosses 0.5, so the descent and ascent are too low. These values
    /// integrate the paper's own limit table numerically, to six decimals.
    @Test(.tags(.imperial, .saltWater), arguments: zip(0..<3, [0.009223, 0.176128, 0.092226]))
    func matchesCorrectedBakerCentralNervousSystemForEachSegment(index: Int, expected: Double) async throws {
        try await given {
            (calculator: GasCalculator(.imperial, water: .salt), segment: try Self.bakerProfile()[index])
        } when: { input in
            try input.calculator.oxygenExposure(through: [input.segment]).result.centralNervousSystem.fraction
        } then: { _, fraction in
            try #expect(#require(fraction).isApproximately(expected, with: .loose))
        }
    }

    /// The totals of the two examples above.
    @Test(.tags(.imperial, .saltWater))
    func accumulatesBakerExampleOverTheWholeDive() async throws {
        try await given {
            GasCalculator(.imperial, water: .salt)
        } when: { sut in
            try sut.oxygenExposure(through: try Self.bakerProfile())
        } then: { sut, calculation in
            #expect(abs(calculation.result.toxicityUnits - 65.404) <= 0.002)
            try #expect(#require(calculation.result.centralNervousSystem.fraction).isApproximately(0.277577, with: .loose))
            #expect(calculation.configuration == sut.configuration)
        }
    }

    // MARK: Coverage

    /// Oxygen at 6 m is 1.6 atm, where the NOAA limit is 45 minutes.
    @Test(.tags(.metric, .saltWater))
    func coversOxygenAtSixMeters() async throws {
        try await given {
            GasCalculator(.metric, water: .salt)
        } when: { sut in
            try sut.oxygenExposure(through: [try Self.stop(at: 6, for: 9)])
        } then: { _, calculation in
            try #expect(#require(calculation.result.centralNervousSystem.fraction).isApproximately(0.2))
        }
    }

    /// Oxygen at 20 ft is 1 + 20 / 33 = 1.606 atm, past the normal limits.
    @Test(.tags(.imperial, .saltWater))
    func oxygenAtTwentyFeetIsUndefined() async throws {
        try await given {
            (calculator: GasCalculator(.imperial, water: .salt),
             shallow: try Self.stop(at: 10, for: 10),
             first: try Self.stop(at: 20, for: 10),
             second: try Self.stop(at: 25, for: 5))
        } when: { input in
            try input.calculator.oxygenExposure(through: [input.shallow, input.first, input.second, input.shallow])
        } then: { input, calculation in
            #expect(calculation.result.centralNervousSystem == .undefined(input.first))
            let units = try [input.shallow, input.first, input.second, input.shallow]
                .map { try input.calculator.oxygenExposure(through: [$0]).result.toxicityUnits }
                .reduce(0, +)
            #expect(units > 0)
            #expect(calculation.result.toxicityUnits.isApproximately(units))
        }
    }

    @Test(arguments: TestConfiguration.allCases)
    func coversEveryMixAtItsMaximumOperatingDepth(configuration: TestConfiguration) async throws {
        try await given {
            GasCalculator(configuration.units, water: configuration.water)
        } when: { sut in
            try (21...100).map { percent in
                let blend = try Blend.enrichedAir(Double(percent) / 100)
                let depth = Depth(try sut.maximumOperatingDepth(for: 1.6, in: blend).result.value)
                let segment = try DiveSegment(start: depth, end: depth, duration: 45, blend: blend)
                return try sut.oxygenExposure(through: [segment]).result.centralNervousSystem.fraction
            }
        } then: { _, fractions in
            #expect(fractions.count == 80)
            #expect(fractions.allSatisfy { $0?.isApproximately(1, with: .loose) == true })
        }
    }

    // MARK: Profiles

    @Test
    func emptyProfileHasNoExposure() async throws {
        try await given {
            GasCalculator(.metric, water: .salt)
        } when: { sut in
            try sut.oxygenExposure(through: [])
        } then: { _, calculation in
            #expect(calculation.result == .init(toxicityUnits: 0, centralNervousSystem: .fraction(0)))
        }
    }

    /// The model's NaN totals would throw if it were called.
    @Test
    func zeroDurationSegmentsAreSkipped() async throws {
        try await given {
            GasCalculator(.metric, water: .salt)
        } when: { sut in
            try sut.oxygenExposure(
                through: [try Self.stop(at: 40, for: 0)],
                using: .init(toxicityUnits: { _, _, _ in .nan }, centralNervousSystem: { _, _, _ in .nan }))
        } then: { _, calculation in
            #expect(calculation.result == .init(toxicityUnits: 0, centralNervousSystem: .fraction(0)))
        }
    }

    // MARK: Custom models

    @Test
    func replacingOneClosureLeavesTheOtherAlone() async throws {
        try await given {
            var model = OxygenExposure.Model.baker
            model.centralNervousSystem = { accumulated, _, duration in accumulated + duration / 100 }
            return (calculator: GasCalculator(.imperial, water: .salt), model: model)
        } when: { input in
            try input.calculator.oxygenExposure(through: try Self.bakerProfile(), using: input.model).result
        } then: { input, result in
            let baker = try input.calculator.oxygenExposure(through: try Self.bakerProfile()).result
            #expect(result.toxicityUnits == baker.toxicityUnits)
            try #expect(#require(result.centralNervousSystem.fraction).isApproximately(0.55))
        }
    }

    /// Doubling the total before adding shows that each call gets the last
    /// one's result. Oxygen at 10 m and 20 m is 2 and 3 atm.
    @Test
    func modelsReceiveTheRunningTotalPressuresAndDuration() async throws {
        try await given {
            OxygenExposure.Model(
                toxicityUnits: { accumulated, oxygen, duration in 2 * accumulated + oxygen.from + 10 * oxygen.to + 100 * duration },
                centralNervousSystem: { accumulated, oxygen, duration in 3 * accumulated + oxygen.from + 10 * oxygen.to + 100 * duration })
        } when: { model in
            try GasCalculator(.metric, water: .salt).oxygenExposure(
                through: [
                    try DiveSegment(start: 10, end: 20, duration: 4, blend: .enrichedAir(1)),
                    try DiveSegment(start: 20, end: 10, duration: 5, blend: .enrichedAir(1))
                ],
                using: model).result
        } then: { _, result in
            // Segments give 2 + 30 + 400 = 432 and 3 + 20 + 500 = 523.
            #expect(result.toxicityUnits.isApproximately(2 * 432 + 523))
            try #expect(#require(result.centralNervousSystem.fraction).isApproximately(3 * 432 + 523))
        }
    }

    /// The model covers only 1 atm, so a later call at the surface would give a fraction.
    @Test
    func centralNervousSystemStaysUndefined() async throws {
        try await given {
            var model = OxygenExposure.Model.baker
            model.centralNervousSystem = { accumulated, oxygen, _ in oxygen.to > 1 ? nil : accumulated + 1 }
            return (model: model, profile: [try Self.stop(at: 0, for: 1), try Self.stop(at: 5, for: 1), try Self.stop(at: 0, for: 1)])
        } when: { input in
            try GasCalculator(.metric, water: .salt).oxygenExposure(through: input.profile, using: input.model).result
        } then: { input, result in
            #expect(result.centralNervousSystem == .undefined(input.profile[1]))
        }
    }

    // MARK: Invalid results

    @Test(.tags(.error), arguments: [
        (-1.0, DiveKit.Error.Range.lowerBound(-1, 0), "dive.kit.error.range.lower.bound"),
        (Double.infinity, .upperBound(.infinity, .greatestFiniteMagnitude), "dive.kit.error.range.upper.bound")
    ])
    func rejectsInvalidTotals(total: Double, range: DiveKit.Error.Range, key: String.LocalizationValue) async throws {
        try await given {
            Self.models(returning: total)
        } when: { models in
            for model in models {
                try expectThrowsError(
                    when: try GasCalculator(.metric, water: .salt).oxygenExposure(through: [try Self.stop(at: 6, for: 1)], using: model),
                    then: .range(range, Self.callSite)) { error in
                        #expect(error.localizationValue == key)
                    }
            }
        }
    }

    @Test(.tags(.error))
    func rejectsNaNTotals() async throws {
        try await given {
            Self.models(returning: .nan)
        } when: { models in
            for model in models {
                expectThrowsNaNUpperBound(
                    when: try GasCalculator(.metric, water: .salt).oxygenExposure(through: [try Self.stop(at: 6, for: 1)], using: model),
                    callSite: Self.callSite)
            }
        }
    }

    /// 1.7e308 m at 0.5 m per atmosphere overflows to an infinite ambient pressure.
    @Test(.tags(.error))
    func rejectsInfiniteAmbientPressure() async throws {
        try await given {
            GasCalculator(.metric, water: Water(weight: Water.salt.weight, pressure: { .init(increase: .init(0.5, units: $0)) }))
        } when: { sut in
            try expectThrowsError(
                when: try sut.oxygenExposure(through: [try Self.stop(at: 1.7e308, for: 1)]),
                then: .range(.upperBound(.infinity, .greatestFiniteMagnitude), Self.callSite)) { error in
                    #expect(error.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }

    // MARK: Helpers

    private static func bakerProfile() throws -> [DiveSegment] {
        let blend = try Blend.enrichedAir(0.32)
        return [
            try DiveSegment(start: 0, end: 120, duration: 3, blend: blend),
            try DiveSegment(start: 120, end: 120, duration: 22, blend: blend),
            try DiveSegment(start: 120, end: 0, duration: 30, blend: blend)
        ]
    }

    private static func stop(at depth: Depth, for duration: Minutes) throws -> DiveSegment {
        try DiveSegment(start: depth, end: depth, duration: duration, blend: .enrichedAir(1))
    }

    /// Baker's model with each closure in turn returning `total`.
    private static func models(returning total: Double) -> [OxygenExposure.Model] {
        [
            .init(toxicityUnits: { _, _, _ in total }, centralNervousSystem: OxygenExposure.Model.baker.centralNervousSystem),
            .init(toxicityUnits: OxygenExposure.Model.baker.toxicityUnits, centralNervousSystem: { _, _, _ in total })
        ]
    }
}

private extension OxygenExposure.CentralNervousSystem {
    var fraction: Double? {
        guard case let .fraction(fraction) = self else { return nil }
        return fraction
    }
}
