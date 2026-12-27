import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Blend Trimix", .tags(.blend, .technicalDiving))
struct BlendTrimixTests {
    @Test
    func trimix() async throws {
        try await given {
            (oxygen: 0.18, helium: 0.45)
        } when: { fractions in
            try Blend<Blended>.trimix(oxygen: fractions.oxygen, helium: fractions.helium)
        } then: { fractions, blend in
            let oxygen = try blend.fractionalPressure(of: .oxygen)
            let helium = try blend.fractionalPressure(of: .helium)
            let nitrogen = try blend.fractionalPressure(of: .nitrogen)
            #expect(oxygen.value == fractions.oxygen)
            #expect(oxygen.gas == .oxygen)
            #expect(helium.value == fractions.helium)
            #expect(helium.gas == .helium)
            #expect(nitrogen.value.isApproximately(0.37))
            #expect(nitrogen.gas == .nitrogen)
            #expect(blend.totalPressure.isApproximately(1.0))
            #expect(blend.components().count == 3)
        }
    }

    @Test
    func trimixAcceptsFractionsSummingToOne() async throws {
        try await given {
            (oxygen: 0.8, helium: 0.2)
        } when: { fractions in
            try Blend<Blended>.trimix(oxygen: fractions.oxygen, helium: fractions.helium)
        } then: { _, blend in
            let nitrogen = try blend.fractionalPressure(of: .nitrogen)
            #expect(nitrogen.value == 0)
            #expect(blend.totalPressure == 1.0)
        }
    }

    @Test(arguments: [
        (oxygen: 0.0, helium: 0.0, nitrogen: 1.0),
        (oxygen: 1.0, helium: 0.0, nitrogen: 0.0),
        (oxygen: 0.0, helium: 1.0, nitrogen: 0.0)
    ])
    func trimixAcceptsBoundaryValues(oxygen: Double, helium: Double, nitrogen: Double) async throws {
        try await given {
            (oxygen: oxygen, helium: helium)
        } when: { fractions in
            try Blend<Blended>.trimix(oxygen: fractions.oxygen, helium: fractions.helium)
        } then: { fractions, blend in
            let stored = (
                oxygen: try blend.fractionalPressure(of: .oxygen).value,
                helium: try blend.fractionalPressure(of: .helium).value,
                nitrogen: try blend.fractionalPressure(of: .nitrogen).value)
            #expect(stored.oxygen == fractions.oxygen)
            #expect(stored.helium == fractions.helium)
            #expect(stored.nitrogen == nitrogen)
            #expect(blend.totalPressure == 1.0)
        }
    }

    @Test(.tags(.error))
    func trimixRejectsNegativeOxygen() async throws {
        try await given {
            let fraction = -0.01
            let expectedError: Error = .negative(
                .fractionalPressure(fraction),
                "FractionalPressure<Oxygen>.init(of:fractionalPressure:)")
            return (fraction: fraction, expectedError: expectedError)
        } when: { input in
            try expectThrowsError(
                when: try Blend.trimix(oxygen: input.fraction, helium: 0.5),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.negative.fractional.pressure")
                }
        }
    }

    @Test(.tags(.error))
    func trimixRejectsNegativeHelium() async throws {
        try await given {
            let fraction = -0.01
            let expectedError: Error = .negative(
                .fractionalPressure(fraction),
                "FractionalPressure<Helium>.init(of:fractionalPressure:)")
            return (fraction: fraction, expectedError: expectedError)
        } when: { input in
            try expectThrowsError(
                when: try Blend.trimix(oxygen: 0.21, helium: input.fraction),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.negative.fractional.pressure")
                }
        }
    }

    @Test(.tags(.error))
    func trimixRejectsOxygenGreaterThanOne() async throws {
        try await given {
            let fraction = 1.01
            let expectedError: Error = .range(
                .upperBound(fraction, .one),
                "FractionalPressure<Oxygen>.init(of:fractionalPressure:)")
            return (fraction: fraction, expectedError: expectedError)
        } when: { input in
            try expectThrowsError(
                when: try Blend.trimix(oxygen: input.fraction, helium: 0.0),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }

    @Test(.tags(.error))
    func trimixRejectsHeliumGreaterThanOne() async throws {
        try await given {
            let fraction = 1.01
            let expectedError: Error = .range(
                .upperBound(fraction, .one),
                "FractionalPressure<Helium>.init(of:fractionalPressure:)")
            return (fraction: fraction, expectedError: expectedError)
        } when: { input in
            try expectThrowsError(
                when: try Blend.trimix(oxygen: 0.0, helium: input.fraction),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }

    @Test(.tags(.error))
    func trimixRejectsFractionsExceedingOne() async throws {
        try await given {
            let (oxygen, helium) = (0.7, 0.4)
            let expectedError: Error = .range(
                .upperBound(oxygen + helium, .one),
                "Blend<Blended>.trimix(oxygen:helium:)")
            return (oxygen: oxygen, helium: helium, expectedError: expectedError)
        } when: { input in
            try expectThrowsError(
                when: try Blend.trimix(oxygen: input.oxygen, helium: input.helium),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }
}
