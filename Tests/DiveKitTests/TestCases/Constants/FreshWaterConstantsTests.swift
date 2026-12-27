import Testing
@testable import DiveKit
import DiveKitTestSupport

@Suite("Fresh Water Constants", .tags(.constants, .freshWater))
struct FreshWaterConstantsTests {
    @Test(arguments: [
        (units: Units.imperial, value: 62.4, unit: Mass.Unit.pounds, volume: Volume.Unit.cubicFeet),
        (.metric, 1, .kilograms, .liters)
    ])
    func weightConstants(units: Units, value: Double, unit: Mass.Unit, volume: Volume.Unit) async {
        await given {
            Water.fresh
        } when: { water in
            water.weight(units)
        } then: { _, result in
            #expect(result.value.isApproximately(value))
            #expect(result.unit == unit)
            #expect(result.volume == volume)
        }
    }

    @Test(arguments: [
        (units: Units.imperial, value: 34.0, unit: Depth.Unit.feet),
        (.metric, 10.3, .meters)
    ])
    func pressureIncreaseConstants(units: Units, value: Double, unit: Depth.Unit) async {
        await given {
            Water.fresh
        } when: { water in
            water.pressure(units)
        } then: { _, result in
            #expect(result.increase.value.isApproximately(value))
            #expect(result.increase.unit == unit)
        }
    }
}
