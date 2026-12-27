import Testing
@testable import DiveKit
import DiveKitTestSupport

@Suite("Blend Static Members", .tags(.blend))
struct BlendStaticMembersTests {
    @Test
    func air() async throws {
        try await given {
            Blend<Blended>.air
        } when: { blend in
            (oxygen: try blend.fractionalPressure(of: .oxygen), nitrogen: try blend.fractionalPressure(of: .nitrogen))
        } then: { blend, result in
            #expect(result.oxygen.value == 0.21)
            #expect(result.oxygen.gas == .oxygen)
            #expect(result.nitrogen.value == 0.79)
            #expect(result.nitrogen.gas == .nitrogen)
            #expect(blend.totalPressure.isApproximately(1))
            #expect(blend.components().count == 2)
        }
    }

    @Test
    func enrichedAir() async throws {
        try await given {
            0.32
        } when: { oxygenFraction in
            try Blend<Blended>.enrichedAir(oxygenFraction)
        } then: { oxygenFraction, blend in
            let oxygen = try blend.fractionalPressure(of: .oxygen)
            let nitrogen = try blend.fractionalPressure(of: .nitrogen)
            #expect(oxygen.value == oxygenFraction)
            #expect(oxygen.gas == .oxygen)
            #expect(nitrogen.value.isApproximately(0.68))
            #expect(nitrogen.gas == .nitrogen)
            #expect(blend.totalPressure == 1.0)
            #expect(blend.components().count == 2)
        }
    }

    @Test(.tags(.error))
    func enrichedAirRejectsNegativeFraction() async throws {
        try await given {
            let fraction = -0.01
            let expectedError: Error = .negative(
                .fractionalPressure(fraction),
                "FractionalPressure<Oxygen>.init(of:fractionalPressure:)")
            return (fraction: fraction, expectedError: expectedError)
        } when: { input in
            try expectThrowsError(
                when: try Blend.enrichedAir(input.fraction),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.negative.fractional.pressure")
                }
        }
    }

    @Test(.tags(.error))
    func enrichedAirRejectsFractionGreaterThanOne() async throws {
        try await given {
            let fraction = 1.01
            let expectedError: Error = .range(
                .upperBound(fraction, .one),
                "FractionalPressure<Oxygen>.init(of:fractionalPressure:)")
            return (fraction: fraction, expectedError: expectedError)
        } when: { input in
            try expectThrowsError(
                when: try Blend.enrichedAir(input.fraction),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }

    @Test(arguments: [(oxygen: 0.0, nitrogen: 1.0), (oxygen: 1.0, nitrogen: 0.0)])
    func enrichedAirAcceptsBoundaryValues(oxygen: Double, nitrogen: Double) async throws {
        try await given {
            oxygen
        } when: { oxygen in
            try Blend.enrichedAir(oxygen)
        } then: { oxygen, blend in
            let stored = (
                oxygen: try blend.fractionalPressure(of: .oxygen).value,
                nitrogen: try blend.fractionalPressure(of: .nitrogen).value)
            #expect(stored.oxygen == oxygen)
            #expect(stored.nitrogen == nitrogen)
            #expect(blend.totalPressure == 1.0)
        }
    }
}
