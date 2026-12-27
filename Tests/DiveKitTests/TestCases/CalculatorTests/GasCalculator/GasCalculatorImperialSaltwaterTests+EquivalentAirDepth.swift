import Testing
@testable import DiveKit
import DiveKitTestSupport

extension GasCalculatorImperialSaltwaterTests {

    // MARK: equivalentAirDepth(for:with:)

    @Test
    func equivalentAirDepthValidInput() async throws {
        try await given {
            let depth: Depth = 80.0
            let blend = try Blend<Blended>.enrichedAir(0.4)
            return (depth: depth, blend: blend)
        } when: { input in
            try self.sut.equivalentAirDepth(for: input.depth, with: input.blend)
        } then: { _, calculation in
            try expectCalculation(calculation) { result, configuration in
                // (80 + 33) × 0.60 / 0.79 − 33 = 52.822784810126582… ft, by exact decimal arithmetic.
                #expect(result.value.isApproximately(52.82278481012658))
                #expect(result.unit == .feet)
                #expect(configuration == self.sut.configuration)
            }
        }
    }

    @Test
    func equivalentAirDepthIsNegativeWhenTheBlendHasLessNitrogenThanAirAtTheSurface() async throws {
        try await given {
            try Blend<Blended>.enrichedAir(0.32)
        } when: { blend in
            try self.sut.equivalentAirDepth(for: 0, with: blend)
        } then: { _, calculation in
            // (0 + 33) × 0.68 / 0.79 − 33 = −363 / 79 = −4.594936708860759… ft.
            #expect(calculation.result.value.isApproximately(-4.594936708860759))
        }
    }

    @Test
    func equivalentAirDepthUnblendedValidInput() async throws {
        try await given {
            let depth: Depth = 80.0
            let blend = try Blend<Unblended>()
                .adding(.oxygen, pressure: 0.4)
                .filling(with: .nitrogen)
            return (depth: depth, blend: blend)
        } when: { input in
            try self.sut.equivalentAirDepth(for: input.depth, with: input.blend)
        } then: { _, calculation in
            try expectCalculation(calculation) { result, configuration in
                // (80 + 33) × 0.60 / 0.79 − 33 = 52.822784810126582… ft, by exact decimal arithmetic.
                #expect(result.value.isApproximately(52.82278481012658))
                #expect(result.unit == .feet)
                #expect(configuration == self.sut.configuration)
            }
        }
    }

    @Test(.tags(.error))
    func equivalentAirDepthInvalidDepthInput() async throws {
        try await given {
            let depth: Depth = -80.0
            let blend = try Blend<Blended>.enrichedAir(0.4)
            let expectedError: Error = .negative(depth, "GasCalculator.equivalentAirDepth(for:with:)")
            return (depth: depth, blend: blend, expectedError: expectedError)
        } when: { input in
            Result { try self.sut.equivalentAirDepth(for: input.depth, with: input.blend) }
        } then: { input, result in
            try expectThrowsError(when: result.get(), then: input.expectedError) {
                #expect($0.localizationValue == "dive.kit.error.negative.depth")
            }
        }
    }

    @Test(.tags(.error))
    func equivalentAirDepthUnblendedInvalidBlendInput() async throws {
        try await given {
            let depth: Depth = 80.0
            let fractionalPressure = 0.4
            let blend = try Blend<Unblended>(.init(of: .oxygen, fractionalPressure: 0.4))
            let expectedError: Error = .blend(.totalPressure(fractionalPressure, blend), "GasCalculator.equivalentAirDepth(for:with:)")
            return (depth: depth, blend: blend, expectedError: expectedError)
        } when: { input in
            Result { try self.sut.equivalentAirDepth(for: input.depth, with: input.blend) }
        } then: { input, result in
            try expectThrowsError(when: result.get(), then: input.expectedError) {
                #expect($0.localizationValue == "dive.kit.error.blend.total.pressure")
            }
        }
    }
}
