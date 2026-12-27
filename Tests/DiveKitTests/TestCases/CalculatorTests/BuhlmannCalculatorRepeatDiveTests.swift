import Testing
@_spi(Experimental) @testable import DiveKit
@_spi(Experimental) import DiveKitTestSupport

/// Dives that start with inert gas left from an earlier one.
///
/// Expected tensions and limits come from `Tests/Reference/BuhlmannReference.swift`,
/// a separate 38-digit calculation. Tensions match within `1e-12` atmospheres, and
/// each limit is at least 0.18 minutes from a whole one.
@Suite("Bühlmann calculator repeat dives", .tags(.technicalDiving, .buhlmannCalculator))
struct BuhlmannCalculatorRepeatDiveTests {
    @Test
    func restingAtTheSurfaceOnAirLeavesSurfaceTissuesUnchanged() async throws {
        try await given {
            try Self.calculator.surfaceTissues()
        } when: { tissues in
            try Self.calculator.loaded(tissues, through: try Self.surfaceInterval(1_440))
        } then: { tissues, rested in
            for (before, after) in zip(tissues.compartments, rested.compartments) {
                let tensions = (before: try #require(before.tension(of: .nitrogen)), after: try #require(after.tension(of: .nitrogen)))
                #expect(tensions.after.isApproximately(tensions.before))
                #expect(after.tension(of: .helium) == 0)
            }
        }
    }

    @Test
    func surfaceIntervalMatchesIndependentCalculation() async throws {
        try await given {
            let trimix = try Blend.trimix(oxygen: 0.21, helium: 0.35)
            return [
                try DiveSegment(start: .init(0), end: .init(40), duration: .init(2), blend: trimix),
                try DiveSegment(start: .init(40), end: .init(40), duration: .init(8), blend: trimix),
                try DiveSegment(start: .init(40), end: .init(0), duration: .init(4), blend: trimix)
            ]
        } when: { dive in
            try Self.calculator.loaded(try Self.calculator.surfaceTissues(), through: dive + (try Self.surfaceInterval(60)))
        } then: { _, rested in
            for (row, nitrogen, helium) in [
                (0, 0.741304809626928, 0.000000000258503),
                (7, 0.813460136550008, 0.096110882952296),
                (15, 0.756083639678084, 0.047541864065617)
            ] {
                let compartment = rested.compartments[row]
                let tensions = (nitrogen: try #require(compartment.tension(of: .nitrogen)), helium: try #require(compartment.tension(of: .helium)))
                #expect(tensions.nitrogen.isApproximately(nitrogen), "Row \(row)")
                #expect(tensions.helium.isApproximately(helium), "Row \(row)")
            }
        }
    }

    @Test(arguments: [
        (surfaceInterval: 10.0, limit: 28.0),
        (surfaceInterval: 60, limit: 40),
        // As long as for a first dive.
        (surfaceInterval: 180, limit: 42)
    ])
    func noDecompressionLimitMatchesIndependentCalculation(surfaceInterval: Double, limit: Double) async throws {
        try await given {
            [
                try DiveSegment(start: .init(0), end: .init(30), duration: .init(2), blend: .air),
                try DiveSegment(start: .init(30), end: .init(30), duration: .init(10), blend: .air),
                try DiveSegment(start: .init(30), end: .init(0), duration: .init(3), blend: .air)
            ]
        } when: { dive in
            let rested = try Self.calculator.loaded(
                try Self.calculator.surfaceTissues(),
                through: dive + (try Self.surfaceInterval(surfaceInterval)))
            return try Self.calculator.noDecompressionLimit(of: rested, at: .init(18), breathing: .air).result
        } then: { _, result in
            #expect(result == .minutes(.init(limit)))
        }
    }

    @Test
    func repeatedDiveNeedsLongerStopsUntilTheTissuesClear() async throws {
        try await given { () throws -> (first: DecompressionSchedule, surfaced: BuhlmannCalculator.Tissues) in
            let bottom = try Self.calculator.loaded(try Self.calculator.surfaceTissues(), through: try Self.decompressionDive)
            let first = try Self.calculator.schedule(of: bottom, from: .init(40), breathing: .air, switchingTo: []).result
            return (first, try Self.calculator.loaded(bottom, through: first.segments))
        } when: { sut in
            // Five days is more than 11 half-times of the slowest compartment.
            (afterAnHour: try Self.repeatedDive(from: sut.surfaced, surfaceInterval: 60),
             afterFiveDays: try Self.repeatedDive(from: sut.surfaced, surfaceInterval: 7_200))
        } then: { sut, repeated in
            #expect(Self.stopTime(of: repeated.afterAnHour) > Self.stopTime(of: sut.first))
            #expect(repeated.afterFiveDays == sut.first)
        }
    }
}

private extension BuhlmannCalculatorRepeatDiveTests {
    /// A metric salt-water calculator with GF 30/85 and the default ascent.
    static var calculator: BuhlmannCalculator {
        get throws { try BuhlmannCalculatorTests.calculator }
    }

    /// Air to 40 m in 2 minutes, and 25 minutes there.
    static var decompressionDive: [DiveSegment] {
        get throws {
            [
                try DiveSegment(start: .init(0), end: .init(40), duration: .init(2), blend: .air),
                try DiveSegment(start: .init(40), end: .init(40), duration: .init(25), blend: .air)
            ]
        }
    }

    /// Returns `minutes` at the surface, breathing air.
    static func surfaceInterval(_ minutes: Double) throws -> [DiveSegment] {
        [try DiveSegment(start: .init(0), end: .init(0), duration: .init(minutes), blend: .air)]
    }

    /// Returns the ascent from another ``decompressionDive`` after a surface interval.
    static func repeatedDive(from surfaced: BuhlmannCalculator.Tissues, surfaceInterval minutes: Double) throws -> DecompressionSchedule {
        try calculator.schedule(
            of: try calculator.loaded(surfaced, through: try surfaceInterval(minutes) + decompressionDive),
            from: .init(40),
            breathing: .air,
            switchingTo: []).result
    }

    /// Returns the total time of a schedule's stops, in minutes.
    static func stopTime(of schedule: DecompressionSchedule) -> Double {
        schedule.segments
            .filter { $0.start == $0.end }
            .reduce(0) { $0 + $1.duration.value }
    }
}
