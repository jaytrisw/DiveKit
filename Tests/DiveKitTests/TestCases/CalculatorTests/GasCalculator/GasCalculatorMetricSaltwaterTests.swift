import Testing
@testable import DiveKit
import DiveKitTestSupport

@Suite("Gas calculator, metric salt water", .tags(.gasCalculator, .saltWater, .metric))
struct GasCalculatorMetricSaltwaterTests {

    @Test
    func metricSaltwaterSurfaceAirConsumption() async throws {
        try await given {
            GasCalculator(.metric, water: .salt)
        } when: { sut in
            try sut.surfaceAirConsumption(
                at: 15,
                for: 10,
                consuming: 40)
        } then: { sut, calculation in
            #expect(calculation.result.value.isApproximately(1.6))
            #expect(calculation.result.unit == .perMinute(.bar))
            #expect(calculation.configuration == sut.configuration)
        }
    }

    @Test
    func respiratoryMinuteVolumeWithLiterTank() async throws {
        try await given {
            GasCalculator(.metric, water: .salt)
        } when: { sut in
            try sut.respiratoryMinuteVolume(
                at: 0,
                for: 1,
                consuming: 1,
                with: Tank(
                    blend: .air,
                    size: .init(volume: 12, ratedPressure: 200, unit: .liters)))
        } then: { sut, calculation in
            #expect(calculation.result.value.isApproximately(12))
            #expect(calculation.result.unit == .perMinute(.liters))
            #expect(calculation.configuration == sut.configuration)
        }
    }

    @Test
    func respiratoryMinuteVolumeWithCubicFootTank() async throws {
        try await given {
            GasCalculator(.metric, water: .salt)
        } when: { sut in
            try sut.respiratoryMinuteVolume(
                at: 0,
                for: 1,
                consuming: 1,
                with: Tank.cubicFeet(80, ratedPressure: 3000, with: .air))
        } then: { sut, calculation in
            // 80 ft³ / 3000 psi × 28.316846592 L/ft³ / 0.06894757293168362 bar/psi = 10.952030318285505… L/min.
            #expect(calculation.result.value.isApproximately(10.952030318285505))
            #expect(calculation.result.unit == .perMinute(.liters))
            #expect(calculation.configuration == sut.configuration)
        }
    }
}
