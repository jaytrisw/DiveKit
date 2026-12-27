import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Bühlmann calculator schedule", .tags(.technicalDiving, .buhlmannCalculator, .gasCalculator))
struct BuhlmannCalculatorScheduleTests {
    @Test(arguments: [
        // A maximum operating depth within 1e-12 times itself of the start or a stop is that depth.
        (maximumOperatingDepth: 14.999999999999996, from: 40.0, expected: 15.0),
        (maximumOperatingDepth: 15.000000000000004, from: 40, expected: 15),
        (maximumOperatingDepth: 22.500000000000004, from: 22.5, expected: 22.5),
        // The start wins over an equally close stop.
        (maximumOperatingDepth: 15, from: 15.000000000000002, expected: 15.000000000000002),
        // Anything else is unchanged.
        (maximumOperatingDepth: 14.9999999, from: 40, expected: 14.9999999),
        (maximumOperatingDepth: 22, from: 40, expected: 22),
        (maximumOperatingDepth: 0, from: 40, expected: 0),
        (maximumOperatingDepth: -1, from: 40, expected: -1)
    ])
    func switchDepthRemovesRounding(maximumOperatingDepth: Double, from depth: Double, expected: Double) async {
        await given {
            BuhlmannCalculator(configuration: Self.configuration)
        } when: { calculator in
            calculator.switchDepth(at: maximumOperatingDepth, from: .init(depth))
        } then: { _, switchDepth in
            #expect(switchDepth == Depth(expected))
        }
    }

    @Test
    func gasIsBreathedAtTheStopItsRoundedDepthMisses() async throws {
        // 1.4 atmospheres of oxygen in nitrox 56 is 15 m, but calculated as 14.999999999999996 m.
        try await given {
            try Self.calculator(switchPartialPressure: 1.4, low: 0.2, high: 0.85)
        } when: { calculator in
            try calculator.schedule(
                of: try Self.tissues(of: calculator),
                from: .init(40),
                breathing: .air,
                switchingTo: [try .enrichedAir(0.56)])
        } then: { _, schedule in
            let stops = schedule.result.segments.filter { $0.start == $0.end }
            let nitrox = try Blend.enrichedAir(0.56)
            #expect(stops.contains { $0.start == Depth(18) && $0.blend == .air })
            #expect(stops.first { $0.blend == nitrox }?.start == Depth(15))
        }
    }

    @Test
    func matchesTheTableWithTheCalculatorsSettings() async throws {
        // Nitrox 50 at 1.6 is 22 m, and oxygen is 6 m.
        try await given {
            try Self.calculator()
        } when: { calculator in
            (calculator: try calculator.schedule(
                of: try Self.tissues(of: calculator),
                from: .init(40),
                breathing: .air,
                switchingTo: [try .enrichedAir(0.5), try .enrichedAir(1)]),
             table: try Buhlmann.Table.zhl16c.schedule(
                of: try Self.tissues(of: calculator).compartments,
                from: .init(40),
                breathing: .air,
                switches: [.init(22): try .enrichedAir(0.5), .init(6): try .enrichedAir(1)],
                ascent: calculator.settings.ascent,
                configuration: Self.configuration))
        } then: { _, schedules in
            #expect(schedules.calculator == schedules.table)
            #expect(schedules.calculator.result.segments.count > 1)
        }
    }

    @Test
    func errorsCarryTheCalculatorsCallSite() async throws {
        try await given {
            try Self.calculator()
        } when: { calculator in
            try expectThrowsError(
                when: try calculator.schedule(
                    of: try calculator.surfaceTissues(),
                    from: .init(-1),
                    breathing: .air,
                    switchingTo: []),
                then: .negative(.depth(.init(-1)), "BuhlmannCalculator.schedule(of:from:breathing:switchingTo:)")) { error in
                    #expect(error.localizationValue == "dive.kit.error.negative.depth")
                }
        }
    }

    @Test
    func rejectsGasThatExceedsTheSwitchPressureAtTheSurface() async throws {
        // Oxygen at 0.5 atmospheres would need a depth of -5 m, which is reported rather than adjusted.
        try await given {
            try Self.calculator(switchPartialPressure: 0.5)
        } when: { calculator in
            try expectThrowsError(
                when: try calculator.schedule(
                    of: try calculator.surfaceTissues(),
                    from: .init(30),
                    breathing: .air,
                    switchingTo: [try .enrichedAir(1)]),
                then: .negative(.depth(.init(-5)), "BuhlmannCalculator.schedule(of:from:breathing:switchingTo:)")) { error in
                    #expect(error.localizationValue == "dive.kit.error.negative.depth")
                }
        }
    }
}

private extension BuhlmannCalculatorScheduleTests {
    static let configuration = Configuration(units: .metric, water: .salt)

    static func calculator(
        switchPartialPressure: Double = 1.6,
        low: Double = 1,
        high: Double = 1) throws -> BuhlmannCalculator {
            var settings = BuhlmannCalculator.Settings.defaults(for: .metric)
            settings.gradientFactors = try .init(low: .init(low), high: .init(high))
            settings.switchPartialPressure = .init(switchPartialPressure)
            return .init(configuration: configuration, settings: settings)
        }

    static func tissues(of calculator: BuhlmannCalculator) throws -> BuhlmannCalculator.Tissues {
        try calculator.loaded(
            try calculator.surfaceTissues(),
            through: [try .init(start: .init(40), end: .init(40), duration: .init(30), blend: .air)])
    }
}
