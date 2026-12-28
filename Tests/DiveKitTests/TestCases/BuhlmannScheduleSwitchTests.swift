import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Bühlmann schedule gas switches", .tags(.technicalDiving, .buhlmann))
struct BuhlmannScheduleSwitchTests {
    @Test
    func ascentsJoinAndSwitchAtExactDepthBeforeFirstStop() async throws {
        try await given {
            try BuhlmannScheduleReferenceTests.compartments(
                breathing: try .trimix(oxygen: 0.21, helium: 0),
                at: 40,
                runtime: 25)
        } when: { compartments in
            try BuhlmannScheduleReferenceTests.table.schedule(
                of: compartments,
                from: .init(40),
                breathing: try .trimix(oxygen: 0.21, helium: 0),
                switches: [.init(22): try .trimix(oxygen: 0.5, helium: 0)],
                gradientFactors: BuhlmannScheduleTests.gradientFactors,
                ascent: try .init(rate: .init(10), stopInterval: .init(3), lastStop: .init(3)),
                configuration: BuhlmannScheduleReferenceTests.configuration).result
        } then: { _, schedule in
            let air = try Blend.trimix(oxygen: 0.21, helium: 0)
            let nitrox = try Blend.trimix(oxygen: 0.5, helium: 0)
            let first = try #require(schedule.segments.first)
            #expect([first.start.value, first.end.value] == [40, 22])
            #expect(first.duration.value.isApproximately(1.8))
            #expect(first.blend == air)
            let second = try #require(schedule.segments.dropFirst().first)
            #expect([second.start.value, second.end.value] == [22, 18])
            #expect(second.duration.value.isApproximately(0.4))
            #expect(second.blend == nitrox)
        }
    }

    @Test
    func freeAscentStopsAtEachSwitchSharingAStop() async throws {
        // Both switches round down to the 21 m stop, which the free ascent passes.
        try await given {
            try BuhlmannScheduleReferenceTests.compartments(
                breathing: try .trimix(oxygen: 0.21, helium: 0),
                at: 40,
                runtime: 25)
        } when: { compartments in
            try BuhlmannScheduleReferenceTests.table.schedule(
                of: compartments,
                from: .init(40),
                breathing: try .trimix(oxygen: 0.21, helium: 0),
                switches: [.init(22): try .trimix(oxygen: 0.45, helium: 0), .init(21.5): try .trimix(oxygen: 0.5, helium: 0)],
                gradientFactors: BuhlmannScheduleTests.gradientFactors,
                ascent: try .init(rate: .init(10), stopInterval: .init(3), lastStop: .init(3)),
                configuration: BuhlmannScheduleReferenceTests.configuration).result
        } then: { _, schedule in
            let blends = try [0.21, 0.45, 0.5].map { try Blend.trimix(oxygen: $0, helium: 0) }
            let ascents = schedule.segments.prefix(3)
            #expect(ascents.map { [$0.start.value, $0.end.value] } == [[40, 22], [22, 21.5], [21.5, 18]])
            #expect(ascents.map(\.blend) == blends)
        }
    }

    @Test
    func switchesSharingAStopAreUndoneTogether() async throws {
        // As the reference "Air, 45 m, EAN50 at 22 m undone at the first stop", with a second
        // switch before the 21 m stop, which the tissues do not tolerate on arrival.
        try await given {
            try BuhlmannScheduleReferenceTests.compartments(
                breathing: try .trimix(oxygen: 0.21, helium: 0),
                at: 45,
                runtime: 40)
        } when: { compartments in
            try BuhlmannScheduleReferenceTests.table.schedule(
                of: compartments,
                from: .init(45),
                breathing: try .trimix(oxygen: 0.21, helium: 0),
                switches: [.init(22): try .trimix(oxygen: 0.45, helium: 0), .init(21.5): try .trimix(oxygen: 0.5, helium: 0)],
                gradientFactors: BuhlmannScheduleTests.gradientFactors,
                ascent: try .init(rate: .init(10), stopInterval: .init(3), lastStop: .init(3)),
                configuration: BuhlmannScheduleReferenceTests.configuration).result
        } then: { _, schedule in
            let blends = try [0.21, 0.21, 0.21, 0.5].map { try Blend.trimix(oxygen: $0, helium: 0) }
            let segments = schedule.segments.prefix(4)
            #expect(segments.map { [$0.start.value, $0.end.value] } == [[45, 24], [24, 24], [24, 21], [21, 21]])
            #expect(segments.map(\.blend) == blends)
        }
    }

    // MARK: - Undone switches

    @Test(arguments: [
        // As in the rule test `groupOfSwitchesIsUndone`: 3.2 at 21 m, which allows only 3.1.
        (offGassing: 0.3, undone: [22, 21.5]),
        // As in the rule test `groupOfSwitchesIsKept`: 3.05 at 21 m.
        (offGassing: 0.75, undone: [])
    ])
    func undoneSwitchesAreReported(offGassing: Double, undone: [Double]) async throws {
        try await given {
            BuhlmannScheduleRuleTests.offGassing(offGassing)
        } when: { model in
            try Self.schedule(
                from: 24,
                tension: 3.3,
                switches: [22: BuhlmannScheduleRuleTests.gasB, 21.5: BuhlmannScheduleRuleTests.gasC],
                using: model)
        } then: { _, result in
            #expect(result.undone.map(\.depth) == undone)
        }
    }

    @Test
    func switchAtTheFirstStopIsNotUndone() async throws {
        // 3.0 allows 21 m, but the ascent there, which starts at an inspired pressure of 3.9,
        // raises it to 3.3. The diver has to stop at 21 m, and breathes the new gas there. After
        // a minute it is 2.7, which 18 m allows.
        try await given {
            Tissue.Loading { tension, inspired, _, duration in
                guard inspired.from != inspired.to else { return max(tension - 0.6 * duration, 0) }
                return inspired.from > 3 ? tension + 0.3 : tension
            }
        } when: { model in
            try Self.schedule(from: 40, tension: 3, switches: [21: BuhlmannScheduleRuleTests.gasB], using: model)
        } then: { _, result in
            #expect(result.schedule.result.segments.prefix(2) == [
                BuhlmannScheduleRuleTests.segment(40, 21, 19.0 / 9, BuhlmannScheduleRuleTests.gasA),
                BuhlmannScheduleRuleTests.segment(21, 21, 1, BuhlmannScheduleRuleTests.gasB)
            ])
            #expect(result.undone.isEmpty)
        }
    }

    @Test
    func directAscentUndoesNothing() async throws {
        try await given {
            BuhlmannScheduleRuleTests.offGassing(0)
        } when: { model in
            try Self.schedule(from: 24, tension: 1, switches: [22: BuhlmannScheduleRuleTests.gasB], using: model)
        } then: { _, result in
            #expect(result.schedule.result.segments.count == 1)
            #expect(result.undone.isEmpty)
        }
    }
}

private extension BuhlmannScheduleSwitchTests {
    /// The schedule of one compartment, whose tolerated pressure is its tension.
    static func schedule(
        from depth: Double,
        tension: Double,
        switches: [Double: Blend<Blended>],
        using model: Tissue.Loading) throws -> (schedule: Calculation<DecompressionSchedule>, undone: [Buhlmann.Ascent.GasSwitch]) {
            let table = Buhlmann.Table([
                .init(
                    nitrogen: try .init(of: .nitrogen, halfTime: .init(5), a: .init(0), b: 1),
                    helium: try .init(of: .helium, halfTime: .init(5), a: .init(0), b: 1))
            ])
            return try table.schedule(
                of: [.init(try .init(of: .nitrogen, halfTime: .init(5), tension: .init(tension)))],
                from: .init(depth),
                breathing: BuhlmannScheduleRuleTests.gasA,
                switches: BuhlmannScheduleRuleTests.switches(switches),
                gradientFactors: .init(low: .init(0.3), high: .init(0.85)),
                ascent: try .init(rate: .init(9), stopInterval: .init(3), lastStop: .init(3)),
                configuration: .init(units: .metric, water: .salt),
                using: model,
                "Site")
        }
}
