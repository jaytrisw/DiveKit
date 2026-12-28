import DiveKitTestSupport
import Testing
@_spi(Experimental) @testable import DiveKit

/// Checks the exact text of each type that a log message can contain.
@Suite("Log descriptions", .tags(.logging))
struct LogDescriptionTests {
    private static let air = "Nitrogen 0.79 Oxygen 0.21"

    @Test func numbersHaveNoUnit() {
        #expect(Depth(30).logDescription == "30.0")
        #expect(Mass(10).logDescription == "10.0")
        #expect(Minutes(12.5).logDescription == "12.5")
        #expect(Pressure(200).logDescription == "200.0")
        #expect(Volume(12).logDescription == "12.0")
    }

    @Test func resultsHaveAUnit() throws {
        let physics = PhysicsCalculator(.imperial, water: .salt)
        let gas = GasCalculator(.metric, water: .salt)

        #expect(try physics.atmospheresAbsolute(at: 33).logDescription == "2.0 atmospheres")
        #expect(try physics.airVolumeToSurface(from: 33, with: 10).logDescription == "20.0 cubicFeet")
        #expect(try gas.surfaceAirConsumption(at: 10, for: 10, consuming: 40).logDescription == "2.0 bar per minute")
        #expect(try gas.partialPressure(of: Oxygen(), in: .enrichedAir(0.4), at: 10).logDescription == "0.8 atm")
    }

    @Test func gasesAndBlends() throws {
        #expect(try FractionalPressure(of: Neon(), fractionalPressure: 0.5).logDescription == "Neon 0.5")
        #expect(PartialPressure<Oxygen>(1.4).logDescription == "1.4 atm")
        #expect(try FractionalPressure(of: Oxygen(), fractionalPressure: 0.21).logDescription == "Oxygen 0.21")
        #expect(Blend.air.logDescription == Self.air)
        #expect(try Blend.trimix(oxygen: 0.25, helium: 0.25).logDescription == "Helium 0.25 Nitrogen 0.5 Oxygen 0.25")
        #expect(Blend<Unblended>().logDescription == "no gases")
        #expect([Blend.air, .air].logDescription == "[\(Self.air), \(Self.air)]")
        #expect([Blend<Blended>]().logDescription == "[]")
    }

    @Test func equipmentAndBuoyancy() {
        let tank = Tank(blend: .air, size: .init(volume: 80, ratedPressure: 3_000, unit: .cubicFeet))

        #expect(tank.logDescription == "80.0 cubicFeet rated at 3000.0 of \(Self.air)")
        #expect(Object(weight: 10, volume: 2).logDescription == "weight 10.0 and volume 2.0")
        #expect(Buoyancy.positive(4).logDescription == "positive 4.0")
        #expect(Buoyancy.negative(4).logDescription == "negative 4.0")
        #expect(Buoyancy.neutral.logDescription == "neutral")
    }

    @Test func profilesAndSchedules() throws {
        let segment = try DiveSegment(start: 0, end: 30, duration: 2, blend: .air)
        let text = "0.0 to 30.0 in 2.0 min on \(Self.air)"

        #expect(segment.logDescription == text)
        #expect(DecompressionSchedule(segments: [segment, segment]).logDescription == "[\(text), \(text)]")
        #expect(NoDecompressionLimit.minutes(12).logDescription == "12.0 minutes")
        #expect(NoDecompressionLimit.unlimited.logDescription == "unlimited")
        #expect(NoDecompressionLimit.exceeded.logDescription == "exceeded")
        #expect(
            OxygenExposure(toxicityUnits: 20, centralNervousSystem: .fraction(0.25)).logDescription
                == "20.0 OTU and CNS 0.25")
        #expect(
            OxygenExposure(toxicityUnits: 20, centralNervousSystem: .undefined(segment)).logDescription
                == "20.0 OTU and CNS undefined for \(text)")
    }

    @Test func modelsAndSettings() {
        #expect(NarcoticTreatment.bennett(Oxygen()).logDescription == "Oxygen potency 1.7")
        #expect(NarcoticTreatment.narcotic(Neon(), potency: .none).logDescription == "Neon potency 0.0")
        #expect(OxygenExposure.Model.baker.logDescription == "model")
        #expect(Buhlmann.Table.zhl16c.logDescription == "zhl16c")
        #expect(Buhlmann.Table([]).logDescription == "custom table of 0 rows")
    }

    @Test func configurations() {
        #expect(
            Configuration(units: .imperial, water: .salt).logDescription
                == "imperial, 33.0 feet per atm, 64.0 pounds per cubicFeet")
        #expect(
            Configuration(units: .metric, water: .fresh).logDescription
                == "metric, 10.3 meters per atm, 1.0 kilograms per liters")
    }

    @Test(.tags(.error), arguments: LogDescriptionTests.errors)
    func errorHasItsPayloadButNoCallSite(error: DiveKit.Error, expected: String) async {
        await given {
            error
        } when: { error in
            error.logDescription
        } then: { _, description in
            #expect(description == expected)
        }
    }
}

private extension LogDescriptionTests {
    static let tank = Tank(blend: .air, size: .init(volume: -12, ratedPressure: 0, unit: .liters))

    /// Every case of every error category.
    static let errors: [(DiveKit.Error, String)] = [
        (.negative(.depth(-1), "Site"), "negative depth -1.0"),
        (.negative(.fractionalPressure(-0.1), "Site"), "negative fractional pressure -0.1"),
        (.negative(.partialPressure(-1.4), "Site"), "negative partial pressure -1.4"),
        (.negative(.minutes(-10), "Site"), "negative minutes -10.0"),
        (.negative(.pressure(-200), "Site"), "negative pressure -200.0"),
        (.negative(.volume(-12), "Site"), "negative volume -12.0"),
        (.negative(.weight(-10), "Site"), "negative weight -10.0"),
        (.tank(.ratedPressure(0, tank), "Site"), "invalid tank, rated pressure 0.0"),
        (.tank(.volume(-12, tank), "Site"), "invalid tank, volume -12.0"),
        (.blend(.totalPressure(0.5, .init()), "Site"), "invalid blend, total pressure 0.5 in no gases"),
        (.blend(.pressureRange(1.5, .init()), "Site"), "invalid blend, pressure 1.5 in no gases"),
        (.blend(.gasAlreadyPresent(Oxygen(), .init()), "Site"), "invalid blend, Oxygen already in no gases"),
        (.blend(.gasNotPresent(Oxygen(), .init()), "Site"), "invalid blend, Oxygen not in no gases"),
        (.range(.lowerBound(-1, 0), "Site"), "out of range, -1.0 is below the lower bound 0.0"),
        (.range(.upperBound(2, 1), "Site"), "out of range, 2.0 is above the upper bound 1.0"),
        (.gas(.metabolic(Oxygen()), "Site"), "invalid gas, Oxygen is metabolic"),
        (.gas(.unmodeled(Neon()), "Site"), "invalid gas, Neon is not modeled")
    ]
}
