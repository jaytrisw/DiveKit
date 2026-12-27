import Testing
@_spi(Experimental) import DiveKit
@_spi(Experimental) import DiveKitTestSupport

@Suite("Bühlmann schedule public interface", .tags(.technicalDiving, .buhlmann, .schreiner))
struct BuhlmannSchedulePublicInterfaceTests {
    @Test(arguments: Profile.all)
    func loadingTheSegmentsReproducesEveryDecision(profile: Profile) async throws {
        // Every expected value comes from the public loading and ceiling methods, not from the schedule.
        try await given {
            try profile.bottom()
        } when: { compartments in
            try profile.schedule(of: compartments)
        } then: { compartments, schedule in
            let segments = schedule.result.segments
            let firstStop = try #require(segments.first { $0.start == $0.end }).start.value
            var tissues = compartments
            var isAtFirstStop = true
            for (segment, following) in zip(segments, segments.dropFirst()) {
                let arrival = tissues
                tissues = try profile.loaded(arrival, through: segment)
                guard segment.start == segment.end else { continue }

                if isAtFirstStop {
                    #expect(try profile.ceiling(of: arrival, at: firstStop, firstStop: firstStop) <= firstStop)
                    isAtFirstStop = false
                }
                let next = following.end.value
                #expect(try profile.ceiling(of: tissues, at: next, firstStop: firstStop) <= next)
                if segment.duration.value > 1 {
                    let earlier = try profile.loaded(arrival, through: segment, lessMinutes: 1)
                    #expect(try profile.ceiling(of: earlier, at: next, firstStop: firstStop) > next)
                }
            }
            #expect(segments.last?.start != segments.last?.end)
        }
    }

    @Test(arguments: Profile.all)
    func segmentsAreContinuousAndMerged(profile: Profile) async throws {
        try await given {
            try profile.bottom()
        } when: { compartments in
            try profile.schedule(of: compartments).result.segments
        } then: { _, segments in
            #expect(segments.first?.start == Depth(profile.depth))
            #expect(segments.last?.end == Depth(0))
            for (segment, following) in zip(segments, segments.dropFirst()) {
                #expect(segment.end == following.start)
                let bothAscend = segment.start != segment.end && following.start != following.end
                #expect(!bothAscend || segment.blend != following.blend)
            }
            for segment in segments where segment.start != segment.end {
                #expect(segment.duration.value.isApproximately((segment.start.value - segment.end.value) / profile.rate))
            }
            for segment in segments where segment.start == segment.end {
                #expect(segment.duration.value >= 1 && segment.duration.value == segment.duration.value.rounded())
            }
        }
    }

    @Test(arguments: Profile.all)
    func compartmentOrderDoesNotChangeTheSchedule(profile: Profile) async throws {
        try await given {
            try profile.bottom()
        } when: { compartments in
            (inOrder: try profile.schedule(of: compartments), reversed: try profile.schedule(of: compartments.reversed()))
        } then: { _, schedules in
            #expect(schedules.inOrder == schedules.reversed)
        }
    }
}

extension BuhlmannSchedulePublicInterfaceTests {
    /// A square dive and the settings its ascent is planned with, in meters and salt water.
    struct Profile: Sendable, CustomTestStringConvertible {
        var testDescription: String
        var depth: Double
        var minutes: Double
        var oxygen = 0.21
        var helium = 0.0

        /// The oxygen fraction of each nitrox to switch to, keyed by switch depth.
        var switches: [Double: Double] = [:]
        var low = 0.3
        var high = 0.85
        var rate = 9.0
        var interval = 3.0
        var lastStop = 3.0

        static let configuration = Configuration(units: .metric, water: .salt)

        static let all: [Self] = [
            .init(testDescription: "Air", depth: 40, minutes: 25),
            .init(testDescription: "Air with nitrox 50", depth: 40, minutes: 25, switches: [22: 0.5]),
            .init(testDescription: "Trimix with two switches", depth: 60, minutes: 20, oxygen: 0.18, helium: 0.45, switches: [21: 0.5, 6: 1]),
            .init(testDescription: "Full gradient factors", depth: 40, minutes: 40, low: 1, high: 1),
            .init(testDescription: "Last stop at 6 m", depth: 40, minutes: 25, lastStop: 6),
            .init(testDescription: "Slow ascent with 0.1 m stops", depth: 30, minutes: 40, low: 0.85, rate: 3, interval: 0.1),
            .init(testDescription: "Start between stops", depth: 10, minutes: 600, low: 0.1, high: 0.4)
        ]

        /// The compartments at the end of the bottom phase.
        func bottom() throws -> [Tissue.Compartment] {
            try loaded(
                try Buhlmann.Table.zhl16c.compartments(nitrogen: .init(0.74)),
                through: .init(start: .init(depth), end: .init(depth), duration: .init(minutes), blend: try .trimix(oxygen: oxygen, helium: helium)))
        }

        func schedule(of compartments: [Tissue.Compartment]) throws -> Calculation<DecompressionSchedule> {
            try Buhlmann.Table.zhl16c.schedule(
                of: compartments,
                from: .init(depth),
                breathing: try .trimix(oxygen: oxygen, helium: helium),
                switches: .init(uniqueKeysWithValues: try switches.map { (.init($0), try .enrichedAir($1)) }),
                gradientFactors: .init(low: .init(low), high: .init(high)),
                ascent: .init(rate: .init(rate), stopInterval: .init(interval), lastStop: .init(lastStop)),
                configuration: Self.configuration)
        }

        func loaded(
            _ compartments: [Tissue.Compartment],
            through segment: DiveSegment,
            lessMinutes: Double = 0) throws -> [Tissue.Compartment] {
                let nitrogen = try Tissue.Inspired(
                    of: .nitrogen,
                    breathing: segment.blend,
                    from: segment.start,
                    to: segment.end,
                    configuration: Self.configuration)
                let helium = try Tissue.Inspired(
                    of: .helium,
                    breathing: segment.blend,
                    from: segment.start,
                    to: segment.end,
                    configuration: Self.configuration)
                return try compartments.map {
                    try #require(try $0.loaded(for: .init(segment.duration.value - lessMinutes), inspired: nitrogen, helium).tracked)
                }
            }

        /// The ceiling at the gradient factor for `depth`, on the line from `low` at the first stop to `high` at the surface.
        func ceiling(of compartments: [Tissue.Compartment], at depth: Double, firstStop: Double) throws -> Double {
            try Buhlmann.Table.zhl16c.ceiling(
                of: compartments,
                gradientFactor: .init(high - (high - low) * depth / firstStop),
                configuration: Self.configuration).result.value
        }
    }
}
