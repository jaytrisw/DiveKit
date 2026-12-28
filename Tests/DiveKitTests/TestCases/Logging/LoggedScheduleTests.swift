import DiveKitTestSupport
import Testing
@_spi(Experimental) @testable import DiveKit

/// Checks what the log entry of a schedule says about the gases offered for it.
@Suite("Logged schedules", .tags(.logging, .technicalDiving, .buhlmannCalculator))
struct LoggedScheduleTests {
    private static let air = "Nitrogen 0.79 Oxygen 0.21"
    private static let nitrox = "Nitrogen 0.5 Oxygen 0.5"

    // MARK: - Text

    @Test(arguments: [
        (isUndone: false, isBreathed: true, expected: "\(nitrox) at 22.0"),
        (isUndone: true, isBreathed: true, expected: "\(nitrox) at 22.0 undone"),
        (isUndone: false, isBreathed: false, expected: "\(nitrox) at 22.0 unused"),
        (isUndone: true, isBreathed: false, expected: "\(nitrox) at 22.0 undone and unused")
    ])
    func eachGasHasItsSwitchDepthAndOutcome(isUndone: Bool, isBreathed: Bool, expected: String) async throws {
        try await given {
            Buhlmann.Ascent.GasSwitch(depth: 22, blend: try .enrichedAir(0.5))
        } when: { gasSwitch in
            LoggedSchedule(
                schedule: try Self.stop(breathing: isBreathed ? gasSwitch.blend : .air),
                switches: [gasSwitch],
                undone: isUndone ? [gasSwitch] : []).logDescription
        } then: { _, description in
            let segment = "21.0 to 21.0 in 1.0 min on \(isBreathed ? Self.nitrox : Self.air)"
            #expect(description == "switches [\(expected)] and segments [\(segment)]")
        }
    }

    @Test func scheduleWithoutGasesHasOnlyItsSegments() async throws {
        try await given {
            try Self.stop(breathing: .air)
        } when: { schedule in
            LoggedSchedule(schedule: schedule, switches: [], undone: []).logDescription
        } then: { _, description in
            #expect(description == "[21.0 to 21.0 in 1.0 min on \(Self.air)]")
        }
    }

    // MARK: - Calculator

    /// The switch depths are `(1.6 / oxygen - 1) × 10` m.
    @Test(arguments: [
        // `BuhlmannScheduleReferenceTests` checks this undone switch against decotengu.
        (depth: 45.0, minutes: 40.0, oxygen: [0.5, 1], expected: "[\(nitrox) at 22.0 undone, Nitrogen 0.0 Oxygen 1.0 at 6.0]"),
        // The second gas takes over at the 21 m stop, so the first is never breathed.
        (depth: 45.0, minutes: 40.0, oxygen: [0.5, 0.51], expected: "[\(nitrox) at 22.0 undone and unused, Nitrogen 0.49 Oxygen 0.51 at 21.37"),
        (depth: 40.0, minutes: 25.0, oxygen: [0.5], expected: "[\(nitrox) at 22.0]"),
        // A direct ascent switches no gas.
        (depth: 30.0, minutes: 4.0, oxygen: [0.5], expected: "[\(nitrox) at 22.0 unused]"),
        // Both depths are below the start, so the shallower one gives the starting gas.
        (depth: 20.0, minutes: 80.0, oxygen: [0.5, 0.4], expected: "[\(nitrox) at 22.0, Nitrogen 0.6 Oxygen 0.4 at 30.0 unused]")
    ])
    func entryHasEveryGasInTheOrderGiven(depth: Double, minutes: Double, oxygen: [Double], expected: String) async throws {
        try await given {
            try oxygen.map { try Blend.enrichedAir($0) }
        } when: { gases in
            try Self.message(from: depth, after: minutes, breathing: .air, switchingTo: gases)
        } then: { _, message in
            #expect(message.contains(": returned switches \(expected)"))
            #expect(message.contains("] and segments [\(depth) to "))
        }
    }

    @Test func gasWithTheSwitchDepthOfAnEarlierOneIsUnused() async throws {
        try await given {
            [try Blend.trimix(oxygen: 0.5, helium: 0.1), try .enrichedAir(0.5)]
        } when: { gases in
            try Self.message(from: 40, after: 30, breathing: .air, switchingTo: gases)
        } then: { _, message in
            #expect(message.contains(": returned switches [Helium 0.1 Nitrogen 0.4 Oxygen 0.5 at 22.0, \(Self.nitrox) at 22.0 unused] and "))
        }
    }

    /// OSLog cuts a line at about 1,024 bytes.
    @Test func switchesOfALongScheduleAreNearTheStart() async throws {
        try await given {
            [
                try Blend.trimix(oxygen: 0.21, helium: 0.35),
                try .trimix(oxygen: 0.35, helium: 0.25),
                try .enrichedAir(0.5),
                try .enrichedAir(1)
            ]
        } when: { gases in
            try Self.message(from: 80, after: 25, breathing: try .trimix(oxygen: 0.14, helium: 0.55), switchingTo: gases)
        } then: { _, message in
            #expect(message.utf8.count > 1_024)
            #expect(message.prefix(1_024).contains("Nitrogen 0.0 Oxygen 1.0 at 6.0] and segments ["))
        }
    }
}

private extension LoggedScheduleTests {
    /// A schedule with one stop.
    static func stop(breathing blend: Blend<Blended>) throws -> Calculation<DecompressionSchedule> {
        .init(
            result: .init(segments: [try .init(start: 21, end: 21, duration: 1, blend: blend)]),
            configuration: .init(units: .metric, water: .salt))
    }

    /// The message of the only entry for the ascent after `minutes` at `depth`.
    static func message(
        from depth: Double,
        after minutes: Double,
        breathing blend: Blend<Blended>,
        switchingTo gases: [Blend<Blended>]) throws -> String {
            var settings = BuhlmannCalculator.Settings.defaults(for: .metric)
            settings.gradientFactors = try .init(low: .init(0.3), high: .init(0.85))
            let calculator = BuhlmannCalculator(configuration: .init(units: .metric, water: .salt), settings: settings)
            let tissues = try calculator.loaded(
                try calculator.surfaceTissues(),
                through: [
                    try .init(start: 0, end: .init(depth), duration: 2, blend: blend),
                    try .init(start: .init(depth), end: .init(depth), duration: .init(minutes), blend: blend)
                ])
            let recorder = LogRecorder()
            _ = try Log.standard.withMode(.enabled(recorder)) {
                try calculator.schedule(of: tissues, from: .init(depth), breathing: blend, switchingTo: gases)
            }
            #expect(recorder.entries.count == 1)
            return try #require(recorder.entries.first).message
        }
}
