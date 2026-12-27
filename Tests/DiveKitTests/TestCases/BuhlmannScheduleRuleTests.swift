import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

/// Tests of each scheduling rule on one compartment whose tolerated pressure is its tension.
///
/// With `a` of `0` and `b` of `1`, Bühlmann's `(P − a·GF) / (GF / b − GF + 1)` is `P` at every
/// gradient factor. The loading models take a fixed amount off the tension each minute, so every
/// expected depth and duration follows from the ambient pressures of the stops by hand: at 10 m per
/// atmosphere, 1.3 at 3 m, 1.6 at 6 m, and so on to 3.4 at 24 m.
@Suite("Bühlmann schedule rules", .tags(.technicalDiving, .buhlmann))
struct BuhlmannScheduleRuleTests {
    @Test
    func toleratedDirectAscentIsTheWholeSchedule() async throws {
        // 1.5 falls by 0.3 a minute for 2 minutes, to 0.9, which the surface allows.
        try await given {
            [Depth(12): Self.gasB]
        } when: { switches in
            try Self.segments(from: 18, tension: 1.5, switches: switches, using: Self.offGassing(0.3))
        } then: { _, segments in
            #expect(segments == [Self.segment(18, 0, 2, Self.gasA)])
        }
    }

    @Test
    func surfaceGivesAnEmptySchedule() async throws {
        // The compartment does not tolerate the surface, but there is nowhere to stop.
        try await given {
            Depth(0)
        } when: { depth in
            try Self.segments(from: depth.value, tension: 3, using: Self.offGassing(0.3))
        } then: { _, segments in
            #expect(segments == [])
        }
    }

    @Test
    func ceilingAboveTheLastStopStillStopsThere() async throws {
        // 1.05 needs 0.5 m, so the last stop is the first, and 0.05 clears within its first minute.
        try await given {
            1.05
        } when: { tension in
            try Self.segments(from: 18, tension: tension, using: Self.offGassingAtStops(0.3))
        } then: { _, segments in
            #expect(segments == [
                Self.segment(18, 3, 15.0 / 9, Self.gasA),
                Self.segment(3, 3, 1, Self.gasA),
                Self.segment(3, 0, 3.0 / 9, Self.gasA)
            ])
        }
    }

    @Test
    func lastStopLastsAMinuteEvenIfTheSurfaceIsTolerated() async throws {
        // The direct ascent fails because it is long; the shorter ascent to 3 m reaches 0.95 at once.
        try await given {
            Tissue.Loading { tension, inspired, _, duration in
                inspired.from != inspired.to && duration < 1.9 ? 0.95 : tension
            }
        } when: { model in
            try Self.segments(from: 18, tension: 1.2, using: model)
        } then: { _, segments in
            #expect(segments.map(\.duration.value) == [15.0 / 9, 1, 3.0 / 9])
        }
    }

    @Test
    func shallowestToleratedStopIsFoundByPressure() async throws {
        // 1.3 atmospheres is the ambient pressure at 3 m, but converts to 3.0000000000000004 m.
        try await given {
            1.3
        } when: { tension in
            try Self.segments(from: 18, tension: tension, using: Self.offGassingAtStops(0.31))
        } then: { _, segments in
            #expect(Self.stops(in: segments) == [Self.segment(3, 3, 1, Self.gasA)])
        }
    }

    @Test(arguments: [
        // The first stop is at 24 m. Each letter is the gas at one stop, from there up to 3 m.
        (switchB: 22.0, switchC: 6.0, breathed: "ABBBBBCC"),
        (switchB: 22.0, switchC: 21.5, breathed: "ACCCCCCC"),
        (switchB: 21.0, switchC: 5.9, breathed: "ABBBBBBC")
    ])
    func gasAtEachStopHasTheShallowestAvailableSwitchDepth(
        switchB: Double,
        switchC: Double,
        breathed: String) async throws {
            // 3.35 needs 23.5 m, and each stop's minute takes off just over the 0.3 between stops.
            try await given {
                Self.switches([switchB: Self.gasB, switchC: Self.gasC])
            } when: { switches in
                try Self.segments(from: 40, tension: 3.35, switches: switches, using: Self.offGassingAtStops(0.31))
            } then: { _, segments in
                let depths: [Double] = [24, 21, 18, 15, 12, 9, 6, 3]
                let blends = breathed.map { $0 == "A" ? Self.gasA : $0 == "B" ? Self.gasB : Self.gasC }
                #expect(Self.stops(in: segments) == zip(depths, blends).map { Self.segment($0, $0, 1, $1) })
                // The gas of a stop is also breathed on the ascent from it.
                #expect(segments.dropFirst().filter { $0.start != $0.end }.map(\.blend) == blends)
            }
        }

    @Test
    func groupOfSwitchesIsKept() async throws {
        // 3.3 falls by 0.75 a minute, so it is 3.05 at 21 m, which allows 3.1.
        try await given {
            Self.switches([22: Self.gasB, 21.5: Self.gasC])
        } when: { switches in
            try Self.segments(from: 24, tension: 3.3, switches: switches, using: Self.offGassing(0.75))
        } then: { _, segments in
            #expect(Array(segments.prefix(4)) == [
                Self.segment(24, 22, 2.0 / 9, Self.gasA),
                Self.segment(22, 21.5, 0.5 / 9, Self.gasB),
                Self.segment(21.5, 21, 0.5 / 9, Self.gasC),
                Self.segment(21, 21, 1, Self.gasC)
            ])
        }
    }

    @Test
    func groupOfSwitchesIsUndone() async throws {
        // 3.3 falls by 0.3 a minute, so it is 3.2 at 21 m, which allows only 3.1. After a minute
        // at 24 m it is 3.0.
        try await given {
            Self.switches([22: Self.gasB, 21.5: Self.gasC])
        } when: { switches in
            try Self.segments(from: 24, tension: 3.3, switches: switches, using: Self.offGassing(0.3))
        } then: { _, segments in
            #expect(Array(segments.prefix(3)) == [
                Self.segment(24, 24, 1, Self.gasA),
                Self.segment(24, 21, 3.0 / 9, Self.gasA),
                Self.segment(21, 21, 1, Self.gasC)
            ])
        }
    }

    @Test
    func switchAtAStopIsNotPartOfTheGroupBeforeIt() async throws {
        // C is changed to at 21 m itself, after the switch to B stands.
        try await given {
            Self.switches([22: Self.gasB, 21: Self.gasC])
        } when: { switches in
            try Self.segments(from: 40, tension: 2.75, switches: switches, using: Self.offGassingAtStops(0.31))
        } then: { _, segments in
            #expect(Array(segments.prefix(4)) == [
                Self.segment(40, 22, 2, Self.gasA),
                Self.segment(22, 21, 1.0 / 9, Self.gasB),
                Self.segment(21, 18, 3.0 / 9, Self.gasC),
                Self.segment(18, 18, 1, Self.gasC)
            ])
        }
    }

    @Test(arguments: [(rate: 9.0, firstStop: 22.5), (rate: 1.0, firstStop: 21.0)])
    func switchIsTriedWhateverTheCeiling(rate: Double, firstStop: Double) async throws {
        // 3.45 needs 24.5 m, deeper than the start. Only a slow ascent brings it to the 3.1 that 21 m allows.
        try await given {
            Self.switches([22: Self.gasB])
        } when: { switches in
            try Self.segments(
                from: 22.5,
                tension: 3.45,
                switches: switches,
                ascent: .init(rate: .init(rate), stopInterval: .init(3), lastStop: .init(3)),
                using: Tissue.Loading { tension, inspired, _, duration in
                    max(tension - 0.3 * duration, inspired.from == inspired.to ? 0 : 1.2)
                })
        } then: { _, segments in
            #expect(Self.stops(in: segments).first?.start == Depth(firstStop))
            #expect(Self.stops(in: segments).first?.blend == (firstStop == 21 ? Self.gasB : Self.gasA))
        }
    }

    @Test
    func startBetweenStopsCanBeTheFirstStop() async throws {
        // 3.2 needs 22 m, whose stop is deeper than the start.
        try await given {
            22.5
        } when: { depth in
            try Self.segments(from: depth, tension: 3.2, using: Self.offGassingAtStops(0.31))
        } then: { _, segments in
            #expect(Self.stops(in: segments).map(\.start.value) == [22.5, 21, 18, 15, 12, 9, 6, 3])
            #expect(segments.first == Self.segment(22.5, 22.5, 1, Self.gasA))
        }
    }

    @Test
    func startShallowerThanTheLastStopStopsWhereItIs() async throws {
        try await given {
            2.0
        } when: { depth in
            try Self.segments(from: depth, tension: 1.4, using: Self.offGassingAtStops(0.31))
        } then: { _, segments in
            #expect(segments == [Self.segment(2, 2, 2, Self.gasA), Self.segment(2, 0, 2.0 / 9, Self.gasA)])
        }
    }

    @Test(arguments: [
        // The shallowest switch depth at or deeper than the start gives the starting gas, even
        // above the last stop, and deeper ones are never used.
        (depth: 2.0, gases: [2.5: Self.gasB, 4.0: Self.gasC], expected: Self.gasB),
        (depth: 20.0, gases: [24.0: Self.gasB, 30.0: Self.gasC], expected: Self.gasB),
        (depth: 20.0, gases: [20.0: Self.gasB, 2.9: Self.gasC], expected: Self.gasB),
        (depth: 20.0, gases: [2.9: Self.gasB], expected: Self.gasA)
    ])
    func oneGasIsBreathedThroughout(
        depth: Double,
        gases: [Double: Blend<Blended>],
        expected: Blend<Blended>) async throws {
            try await given {
                Self.switches(gases)
            } when: { switches in
                try Self.segments(from: depth, tension: 1.7, switches: switches, using: Self.offGassingAtStops(0.31))
            } then: { _, segments in
                #expect(segments.count > 1)
                #expect(segments.allSatisfy { $0.blend == expected })
            }
        }

    @Test
    func ascentsOnEqualBlendsAreOneSegment() async throws {
        // Both switches change to the gas already breathed.
        try await given {
            Self.switches([22: Self.gasA, 12: Self.gasA])
        } when: { switches in
            try Self.segments(from: 40, tension: 1.2, switches: switches, using: Self.offGassingAtStops(0.31))
        } then: { _, segments in
            let ascent = try #require(segments.first)
            #expect(segments.count == 3)
            #expect(ascent.start == Depth(40) && ascent.end == Depth(3))
            #expect(ascent.duration.value.isApproximately(37.0 / 9))
        }
    }

    @Test
    func stopIsTheShortestEvenIfALongerOneIsNotTolerated() async throws {
        // The surface is tolerated after exactly 2 minutes, but not after 1 or from 3 on.
        try await given {
            Tissue.Loading { tension, _, _, duration in duration == 2 ? 0.9 : tension }
        } when: { model in
            try Self.segments(from: 3, tension: 1.2, using: model)
        } then: { _, segments in
            #expect(Self.stops(in: segments) == [Self.segment(3, 3, 2, Self.gasA)])
        }
    }

    @Test
    func stopIsOneLoadingStep() async throws {
        // Only a step of at least 5 minutes changes the tension, so repeated 1-minute steps never would.
        try await given {
            Tissue.Loading { tension, _, _, duration in duration >= 5 ? 0.9 : tension }
        } when: { model in
            try Self.segments(from: 3, tension: 1.2, using: model)
        } then: { _, segments in
            #expect(Self.stops(in: segments) == [Self.segment(3, 3, 5, Self.gasA)])
        }
    }

    @Test
    func stopsMayTakeTheWholeTimeLimit() async throws {
        try await given {
            Tissue.Loading { tension, _, _, duration in duration >= 999 ? 0.9 : tension }
        } when: { model in
            try Self.segments(from: 3, tension: 1.2, using: model)
        } then: { _, segments in
            #expect(Self.stops(in: segments) == [Self.segment(3, 3, 999, Self.gasA)])
        }
    }

    @Test
    func stopDepthsAreExactMultiplesOfAnInexactInterval() async throws {
        // 1.15 needs 1.5 m. Subtracting 0.1 repeatedly would drift from these depths.
        try await given {
            try AscentProfile(rate: .init(9), stopInterval: .init(0.1), lastStop: .init(0.1))
        } when: { ascent in
            try Self.segments(from: 3, tension: 1.145, ascent: ascent, using: Self.offGassingAtStops(0.011))
        } then: { _, segments in
            #expect(Self.stops(in: segments).map(\.start.value) == (0..<15).reversed().map { 0.1 + Double($0) * 0.1 })
        }
    }

    @Test
    func untrackedAndMissingGasesAreIgnoredOrBreathedAtZero() async throws {
        // Helium is not tracked, and pure oxygen has no nitrogen, so the inspired nitrogen is 0.
        try await given {
            [try Blend.trimix(oxygen: 0.2, helium: 0.8), try .enrichedAir(1)]
        } when: { blends in
            try blends.map {
                try Self.segments(
                    from: 3,
                    tension: 1.2,
                    blend: $0,
                    using: Tissue.Loading { tension, inspired, _, _ in inspired.from == 0 && inspired.to == 0 ? 0.9 : tension })
            }
        } then: { blends, segments in
            #expect(segments == blends.map { [Self.segment(3, 0, 3.0 / 9, $0)] })
        }
    }
}

extension BuhlmannScheduleRuleTests {
    static let gasA = Blend.air
    static let gasB = Blend<Blended>((Oxygen(), 0.5), (Nitrogen(), 0.5))
    static let gasC = Blend<Blended>((Oxygen(), 0.8), (Nitrogen(), 0.2))

    /// A model that takes `amount` off the tension each minute.
    static func offGassing(_ amount: Double) -> Tissue.Loading {
        .init { tension, _, _, duration in max(tension - amount * duration, 0) }
    }

    /// A model that takes `amount` off the tension each minute of a stop, and nothing during an ascent.
    static func offGassingAtStops(_ amount: Double) -> Tissue.Loading {
        .init { tension, inspired, _, duration in
            inspired.from == inspired.to ? max(tension - amount * duration, 0) : tension
        }
    }

    static func switches(_ gases: [Double: Blend<Blended>]) -> [Depth: Blend<Blended>] {
        .init(uniqueKeysWithValues: gases.map { (.init($0), $1) })
    }

    static func segment(_ start: Double, _ end: Double, _ duration: Double, _ blend: Blend<Blended>) -> DiveSegment {
        .init(unchecked: .init(start), end: .init(end), duration: .init(duration), blend: blend)
    }

    static func stops(in segments: [DiveSegment]) -> [DiveSegment] {
        segments.filter { $0.start == $0.end }
    }

    static func segments(
        from depth: Double,
        tension: Double,
        blend: Blend<Blended> = gasA,
        switches: [Depth: Blend<Blended>] = [:],
        ascent: AscentProfile? = nil,
        using model: Tissue.Loading) throws -> [DiveSegment] {
            let table = Buhlmann.Table([
                .init(
                    nitrogen: try .init(of: .nitrogen, halfTime: .init(5), a: .init(0), b: 1),
                    helium: try .init(of: .helium, halfTime: .init(5), a: .init(0), b: 1))
            ])
            return try table.schedule(
                of: [.init(try .init(of: .nitrogen, halfTime: .init(5), tension: .init(tension)))],
                from: .init(depth),
                breathing: blend,
                switches: switches,
                gradientFactors: .init(low: .init(0.3), high: .init(0.85)),
                ascent: try ascent ?? .init(rate: .init(9), stopInterval: .init(3), lastStop: .init(3)),
                configuration: .init(units: .metric, water: .salt),
                using: model).result.segments
        }
}
