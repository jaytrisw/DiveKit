import DiveKit
import DiveKitTestSupport
import Testing

/// Conversions between DiveKit's units, through the public interface.
///
/// Expected values are computed with exact fractions from the definitions in
/// Appendix B of NIST Special Publication 811: 1 ft = 0.3048 m, 1 lb =
/// 0.45359237 kg, 1 atm = 101325 Pa, and standard gravity = 9.80665 m/s². One
/// psi is a pound of force on a square inch of 0.0254 m sides. They are compared
/// with a tolerance of 1e-12.
@Suite("Unit conversion", .tags(.unitConversion))
struct UnitConversionTests {
    @Test(arguments: [
        (Depth(100), Depth.Unit.feet, Depth.Unit.meters, 30.48),
        (30, .meters, .feet, 98.4251968503937)
    ])
    func convertsDepth(depth: Depth, unit: Depth.Unit, target: Depth.Unit, expected: Double) async {
        await expectConversion(of: depth, from: unit, to: target, expected: expected)
    }

    @Test(arguments: [
        (Mass(22), Mass.Unit.pounds, Mass.Unit.kilograms, 9.97903214),
        (10, .kilograms, .pounds, 22.046226218487757)
    ])
    func convertsMass(mass: Mass, unit: Mass.Unit, target: Mass.Unit, expected: Double) async {
        await expectConversion(of: mass, from: unit, to: target, expected: expected)
    }

    @Test(arguments: [
        (Pressure(3000), Pressure.Unit.psi, Pressure.Unit.bar, 206.84271879505084),
        (100, .psi, .atmospheres, 6.804596390987773),
        (1, .bar, .psi, 14.50377377302092),
        (1, .bar, .atmospheres, 0.9869232667160128),
        (1, .atmospheres, .psi, 14.695948775513449),
        (1, .atmospheres, .bar, 1.01325)
    ])
    func convertsPressure(
        pressure: Pressure,
        unit: Pressure.Unit,
        target: Pressure.Unit,
        expected: Double) async {
            await expectConversion(of: pressure, from: unit, to: target, expected: expected)
        }

    @Test(arguments: [
        (Volume(80), Volume.Unit.cubicFeet, Volume.Unit.liters, 2265.34772736),
        (12, .liters, .cubicFeet, 0.4237760006578631)
    ])
    func convertsVolume(volume: Volume, unit: Volume.Unit, target: Volume.Unit, expected: Double) async {
        await expectConversion(of: volume, from: unit, to: target, expected: expected)
    }

    @Test
    func convertsRates() async {
        await expectConversion(
            of: Rate<Pressure>(25),
            from: .perMinute(.psi),
            to: .perMinute(.bar),
            expected: 1.7236893232920902)
        await expectConversion(
            of: Rate<Volume>(20),
            from: .perMinute(.liters),
            to: .perMinute(.cubicFeet),
            expected: 0.7062933344297718)
    }

    /// Multiplying each of these by its unit's coefficient and dividing by it
    /// again changes the last digit, so they are unchanged only if they are not
    /// converted. No value can show that for a base unit, whose coefficient is 1.
    @Test
    func theSameUnitReturnsTheValueUnchanged() async {
        await expectNoChange(to: Depth(1.7), in: .feet)
        await expectNoChange(to: Mass(2.9), in: .pounds)
        await expectNoChange(to: Pressure(1.9), in: .psi)
        await expectNoChange(to: Pressure(253), in: .atmospheres)
        await expectNoChange(to: Volume(0.1), in: .cubicFeet)
        await expectNoChange(to: Rate<Pressure>(1.9), in: .perMinute(.psi))
    }

    @Test
    func aResultInTheSameUnitIsUnchanged() async throws {
        try await given {
            // (1.4 / 0.32 − 1) × 33 ft = 111.375 ft, which also changes in the last digit.
            try GasCalculator(configuration: .init(units: .imperial, water: .salt))
                .maximumOperatingDepth(for: 1.4, in: .enrichedAir(0.32)).result
        } when: { result in
            result.converted(to: .feet)
        } then: { result, converted in
            #expect(converted == result)
        }
    }

    @Test
    func valuesThatAreNotFiniteStayAsTheyAre() async {
        await given {
            (nan: Depth(.nan), infinity: Depth(.infinity))
        } when: { depths in
            (
                nan: depths.nan.converted(from: .feet, to: .meters),
                infinity: depths.infinity.converted(from: .feet, to: .meters))
        } then: { _, converted in
            #expect(converted.nan.value.isNaN)
            #expect(converted.infinity.value == .infinity)
        }
    }

    @Test
    func aResultCarriesTheUnitItWasConvertedTo() async throws {
        try await withTestLocalization {
            try await given {
                GasCalculator(configuration: .init(units: .metric, water: .salt))
            } when: { calculator in
                // (1.4 / 0.32 − 1) × 10 m = 33.75 m
                try calculator.maximumOperatingDepth(for: 1.4, in: .enrichedAir(0.32)).result.converted(to: .feet)
            } then: { _, result in
                #expect(result.unit == .feet)
                #expect(result.value.isApproximately(110.72834645669292))
                #expect(Depth(result.value).formatted(
                    .depth(result.unit, style: .short).precision(.fractionLength(1))) == "110.7 ft")
            }
        }
    }

    @Test
    func aRateResultConvertsToARateUnit() async throws {
        try await given {
            GasCalculator(configuration: .init(units: .imperial, water: .salt))
        } when: { calculator in
            // 3000 psi over 30 min at 99 ft, 4 atm, is 25 psi/min at the surface.
            try calculator.surfaceAirConsumption(at: 99, for: 30, start: 3000, end: 0).result
                .converted(to: .perMinute(.bar))
        } then: { _, result in
            #expect(result.unit == .perMinute(.bar))
            #expect(result.value.isApproximately(1.7236893232920902))
        }
    }

    /// The difference that `converted(from:to:)` and `Calculations.md` describe.
    @Test
    func aConvertedDepthUsesTheOtherWaterModel() async throws {
        try await given {
            Depth(99)
        } when: { depth in
            (
                imperial: try PhysicsCalculator(configuration: .init(units: .imperial, water: .salt))
                    .atmospheresAbsolute(at: depth).result.value,
                metric: try PhysicsCalculator(configuration: .init(units: .metric, water: .salt))
                    .atmospheresAbsolute(at: depth.converted(from: .feet, to: .meters)).result.value)
        } then: { _, atmospheres in
            #expect(atmospheres.imperial.isApproximately(4))
            // 1 + 99 × 0.3048 / 10
            #expect(atmospheres.metric.isApproximately(4.01752))
        }
    }
}

private extension UnitConversionTests {
    func expectConversion<Value: DecimalResultRepresentable>(
        of value: Value,
        from unit: Value.Unit,
        to target: Value.Unit,
        expected: Double) async {
            await given {
                value
            } when: { value in
                value.converted(from: unit, to: target)
            } then: { _, converted in
                #expect(converted.value.isApproximately(expected))
            }
        }

    func expectNoChange<Value: DecimalResultRepresentable>(to value: Value, in unit: Value.Unit) async {
        await given {
            value
        } when: { value in
            value.converted(from: unit, to: unit)
        } then: { value, converted in
            #expect(converted == value)
        }
    }
}
