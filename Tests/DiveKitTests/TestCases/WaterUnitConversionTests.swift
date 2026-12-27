import Testing
@testable import DiveKit
import DiveKitTestSupport

/// Water models whose values are in other units than the configuration's.
///
/// Expected values use the exact definitions 1 ft = 0.3048 m, 1 ft³ =
/// 28.316846592 L, and 1 lb = 0.45359237 kg.
@Suite("Water unit conversion", .tags(.physicsCalculator, .buoyancyCalculator, .metric, .imperial))
struct WaterUnitConversionTests {
    @Test(arguments: [
        // 10 m is 32.80839895013123 ft, one atmosphere below the surface.
        (Units.imperial, Water.Pressure.Increase(value: 10, unit: .meters), 32.80839895013123),
        // 33 ft is 10.0584 m.
        (.metric, .init(value: 33, unit: .feet), 10.0584),
        (.metric, .init(value: 10, unit: .meters), 10)
    ])
    func convertsThePressureIncrease(units: Units, increase: Water.Pressure.Increase, atmosphere: Double) async throws {
        try await given {
            Configuration(units: units, water: Water(weight: Water.salt.weight, pressure: { _ in .init(increase: increase) }))
        } when: { configuration in
            (
                pressure: try PhysicsCalculator(configuration: configuration).atmospheresAbsolute(at: .init(atmosphere)),
                depth: try GasCalculator(configuration: configuration).maximumOperatingDepth(for: 0.42, in: .air))
        } then: { _, calculations in
            #expect(calculations.pressure.result.value.isApproximately(2))
            #expect(calculations.depth.result.value.isApproximately(atmosphere))
        }
    }

    @Test(arguments: [
        // 1 kg/L is 28.316846592 / 0.45359237 = 62.42796057614461 lb/ft³.
        (Units.imperial, Water.Weight(1, unit: .kilograms, per: .liters), 62.42796057614461),
        // Only the volume unit differs: 2 lb/L is 56.633693184 lb/ft³.
        (.imperial, .init(2, unit: .pounds, per: .liters), 56.633693184),
        // 62.4 lb/ft³ is 62.4 × 0.45359237 / 28.316846592 = 0.9995521145351127 kg/L.
        (.metric, .init(62.4, unit: .pounds, per: .cubicFeet), 0.9995521145351127),
        (.metric, .init(1.025, unit: .kilograms, per: .liters), 1.025)
    ])
    func convertsTheWaterWeight(units: Units, weight: Water.Weight, expected: Double) async throws {
        try await given {
            BuoyancyCalculator(units, water: Water(weight: { _ in weight }, pressure: Water.salt.pressure))
        } when: { sut in
            // A neutral object that weighs as much as one unit of the water displaces one unit.
            try sut.volumeOfObject(weighing: .init(expected), with: .neutral)
        } then: { _, calculation in
            #expect(calculation.result.value.isApproximately(1))
        }
    }
}
