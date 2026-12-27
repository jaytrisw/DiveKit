import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

/// Switch depths that are exactly a stop or the starting depth, but whose
/// floating-point maximum operating depth is just below it.
///
/// Each exact depth is `(ppO₂ / O₂ − 1) × increase`, calculated with fractions:
/// 1.4 / 0.56 is 5 / 2, so EAN56 at 1.4 switches at 1.5 × 10 m = 15 m.
@Suite("Bühlmann calculator switch depths", .tags(.technicalDiving, .buhlmann, .buhlmannCalculator))
struct BuhlmannCalculatorSwitchDepthTests {
    struct Switch: Sendable, CustomTestStringConvertible {
        let units: Units
        let partialPressure: Double
        let oxygen: Double
        let depth: Double

        var testDescription: String {
            "\(units), O₂ \(oxygen) at \(partialPressure), \(depth)"
        }

        /// A salt-water calculator with GF 30/85 and the default ascent.
        var calculator: BuhlmannCalculator {
            get throws {
                var settings = BuhlmannCalculator.Settings.defaults(for: units)
                settings.gradientFactors = try BuhlmannCalculatorTests.gradientFactors
                settings.switchPartialPressure = .init(partialPressure)
                return .init(configuration: .init(units: units, water: .salt), settings: settings)
            }
        }

        /// Surface tissues after a 2-minute descent and `minutes` at `depth`, on air.
        func tissues(at depth: Double, for minutes: Double) throws -> BuhlmannCalculator.Tissues {
            let calculator = try calculator
            return try calculator.loaded(
                try calculator.surfaceTissues(),
                through: [
                    try DiveSegment(start: .init(0), end: .init(depth), duration: .init(2), blend: .air),
                    try DiveSegment(start: .init(depth), end: .init(depth), duration: .init(minutes), blend: .air)
                ])
        }
    }

    @Test(arguments: [
        Switch(units: .metric, partialPressure: 1.4, oxygen: 0.56, depth: 15),
        Switch(units: .metric, partialPressure: 1.2, oxygen: 0.75, depth: 6),
        Switch(units: .metric, partialPressure: 1.15, oxygen: 0.46, depth: 15),
        Switch(units: .imperial, partialPressure: 1.55, oxygen: 0.55, depth: 60),
        Switch(units: .imperial, partialPressure: 1.05, oxygen: 0.55, depth: 30)
    ])
    func switchesAtAStopThatIsExactlyTheMaximumOperatingDepth(input: Switch) async throws {
        let start = input.units == .metric ? 50.0 : 165
        try await given {
            try input.tissues(at: start, for: 40)
        } when: { tissues in
            try input.calculator.schedule(
                of: tissues,
                from: .init(start),
                breathing: .air,
                switchingTo: [try .enrichedAir(input.oxygen)]).result
        } then: { tissues, schedule in
            let calculator = try input.calculator
            let gas = try Blend.enrichedAir(input.oxygen)
            let expected = try Buhlmann.Table.zhl16c.schedule(
                of: tissues.compartments,
                from: .init(start),
                breathing: .air,
                switches: [.init(input.depth): gas],
                gradientFactors: calculator.settings.gradientFactors,
                ascent: calculator.settings.ascent,
                configuration: calculator.configuration).result
            #expect(schedule == expected)
            #expect(schedule.segments.contains { $0.start.value == input.depth && $0.end.value == input.depth && $0.blend == gas })
        }
    }

    @Test(arguments: [
        Switch(units: .metric, partialPressure: 1.4, oxygen: 0.28, depth: 40),
        Switch(units: .metric, partialPressure: 1.4, oxygen: 0.4, depth: 25),
        Switch(units: .metric, partialPressure: 1.4, oxygen: 0.56, depth: 15),
        Switch(units: .imperial, partialPressure: 1.4, oxygen: 0.28, depth: 132)
    ])
    func breathesAGasFromTheStartWhenItsMaximumOperatingDepthIsExactlyTheStartingDepth(input: Switch) async throws {
        try await given {
            try input.tissues(at: input.depth, for: 60)
        } when: { tissues in
            try input.calculator.schedule(
                of: tissues,
                from: .init(input.depth),
                breathing: .air,
                switchingTo: [try .enrichedAir(input.oxygen)]).result
        } then: { _, schedule in
            let gas = try Blend.enrichedAir(input.oxygen)
            #expect(schedule.segments.first?.start.value == input.depth)
            #expect(schedule.segments.allSatisfy { $0.blend == gas })
        }
    }

    @Test
    func doesNotSwitchAtAStopJustDeeperThanTheMaximumOperatingDepth() async throws {
        // 1.4 / 0.5601 gives 14.9955 m, so the strict limit still rules out the 15 m stop.
        let input = Switch(units: .metric, partialPressure: 1.4, oxygen: 0.5601, depth: 15)
        try await given {
            try input.tissues(at: 50, for: 40)
        } when: { tissues in
            try input.calculator.schedule(
                of: tissues,
                from: .init(50),
                breathing: .air,
                switchingTo: [try .enrichedAir(input.oxygen)]).result
        } then: { _, schedule in
            let stops = schedule.segments.filter { $0.start == $0.end }
            #expect(stops.contains { $0.start.value == 15 && $0.blend == .air })
            let gas = try Blend.enrichedAir(input.oxygen)
            #expect(stops.contains { $0.start.value == 12 && $0.blend == gas })
        }
    }
}
