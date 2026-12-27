import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Bühlmann schedule errors", .tags(.technicalDiving, .buhlmann, .error))
struct BuhlmannScheduleErrorTests {
    static let callSite: CallSite = "Table.schedule(of:from:breathing:switches:gradientFactors:ascent:waterVapor:configuration:using:)"

    @Test(arguments: [
        (depth: -1.0, switchDepths: [], expected: -1.0),
        (depth: 30.0, switchDepths: [-2.0], expected: -2.0),
        // The starting depth is checked before any switch depth, and those from the deepest.
        (depth: -1.0, switchDepths: [.infinity, -2.0], expected: -1.0),
        (depth: 30.0, switchDepths: [-3.0, -2.0, 40.0], expected: -2.0),
        // Switch depths are checked even at the surface, where no gas is switched.
        (depth: 0.0, switchDepths: [-2.0], expected: -2.0)
    ])
    func rejectsNegativeDepth(depth: Double, switchDepths: [Double], expected: Double) async throws {
        try await given {
            Self.switches(at: switchDepths)
        } when: { switches in
            try expectThrowsError(
                when: try Self.schedule(from: depth, switches: switches),
                then: .negative(.depth(.init(expected)), Self.callSite)) { error in
                    #expect(error.localizationValue == "dive.kit.error.negative.depth")
                }
        }
    }

    @Test
    func rejectsNegativeWaterVaporBeforeAnythingElse() async throws {
        try await given {
            Self.configuration(increase: 0)
        } when: { configuration in
            try expectThrowsError(
                when: try Self.schedule(from: -1, waterVapor: -3, configuration: configuration),
                then: .negative(.pressure(.init(-3)), Self.callSite)) { error in
                    #expect(error.localizationValue == "dive.kit.error.negative.pressure")
                }
        }
    }

    @Test(arguments: [
        (depth: Double.infinity, switchDepths: [], waterVapor: 0.06),
        (depth: 30.0, switchDepths: [.infinity, -1.0], waterVapor: 0.06),
        (depth: 30.0, switchDepths: [], waterVapor: .infinity)
    ])
    func rejectsInfinity(depth: Double, switchDepths: [Double], waterVapor: Double) async throws {
        try await given {
            Self.switches(at: switchDepths)
        } when: { switches in
            try expectThrowsError(
                when: try Self.schedule(from: depth, switches: switches, waterVapor: waterVapor),
                then: Self.infinite) { error in
                    #expect(error.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }

    @Test(arguments: [
        (depth: Double.nan, switchDepths: [], waterVapor: 0.06),
        (depth: 30.0, switchDepths: [.nan, .infinity, -1.0], waterVapor: 0.06),
        (depth: 30.0, switchDepths: [], waterVapor: .nan)
    ])
    func rejectsNaN(depth: Double, switchDepths: [Double], waterVapor: Double) async throws {
        try await given {
            Self.switches(at: switchDepths)
        } when: { switches in
            expectThrowsNaNUpperBound(
                when: try Self.schedule(from: depth, switches: switches, waterVapor: waterVapor),
                callSite: Self.callSite)
        }
    }

    @Test(arguments: [(depth: 1e300, switchDepth: 1.0), (depth: 1.0, switchDepth: 1e300)])
    func rejectsInfiniteAmbientPressure(depth: Double, switchDepth: Double) async throws {
        try await given {
            Self.configuration(increase: 1e-10)
        } when: { configuration in
            try expectThrowsError(
                when: try Self.schedule(from: depth, switches: [.init(switchDepth): .air], configuration: configuration),
                then: Self.infinite) { error in
                    #expect(error.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }

    @Test(arguments: [
        (increase: 0.0, expected: Error.Range.lowerBound(0, 0), key: "dive.kit.error.range.lower.bound"),
        (increase: -10, expected: .lowerBound(-10, 0), key: "dive.kit.error.range.lower.bound"),
        (increase: .infinity, expected: .upperBound(.infinity, .greatestFiniteMagnitude), key: "dive.kit.error.range.upper.bound")
    ])
    func rejectsInvalidDepthPerAtmosphere(increase: Double, expected: Error.Range, key: String) async throws {
        // The starting depth is invalid too, but the water is checked first.
        try await given {
            Self.configuration(increase: increase)
        } when: { configuration in
            try expectThrowsError(
                when: try Self.schedule(from: -1, configuration: configuration),
                then: .range(expected, Self.callSite)) { error in
                    #expect(error.localizationValue == .init(key))
                }
        }
    }

    @Test(arguments: [0.0, 30.0])
    func rejectsGasWithoutCoefficients(depth: Double) async throws {
        try await given {
            try Self.compartments() + [.init(try .init(of: .helium, halfTime: .init(4), tension: .init(0.1)))]
        } when: { compartments in
            try expectThrowsError(
                when: try Self.schedule(of: compartments, from: depth),
                then: .gas(.unmodeled(Helium.helium), Self.callSite)) { error in
                    #expect(error.localizationValue == "dive.kit.error.gas.unmodeled")
                }
        }
    }

    @Test(arguments: [0.0, 30.0])
    func rejectsInfiniteToleratedPressure(depth: Double) async throws {
        // Each tension is finite, but their sum and the tolerated pressure are not. That is an
        // error at the surface too, where the schedule would be empty.
        try await given {
            Tissue.Compartment(
                try .init(of: .nitrogen, halfTime: .init(5), tension: .init(.greatestFiniteMagnitude)),
                try .init(of: .helium, halfTime: .init(1.88), tension: .init(.greatestFiniteMagnitude)))
        } when: { compartment in
            try expectThrowsError(
                when: try Self.schedule(of: [compartment], from: depth, using: .init { tension, _, _, _ in tension }),
                then: Self.infinite) { error in
                    #expect(error.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }

    @Test
    func rejectsInfiniteAscentDuration() async throws {
        try await given {
            Rate<Depth>(1e-308)
        } when: { rate in
            try expectThrowsError(
                when: try Self.schedule(from: 30, rate: rate),
                then: Self.infinite) { error in
                    #expect(error.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }

    @Test(arguments: [
        // A stop that never ends, and one of 500 minutes at 6 m that leaves too little time for 500 at 3 m.
        (depth: 30.0, minutes: 1000.0),
        (depth: 6.0, minutes: 500.0)
    ])
    func rejectsStopsOverTheTimeLimit(depth: Double, minutes: Double) async throws {
        try await given {
            Tissue.Loading { tension, _, _, duration in duration >= minutes ? tension - 1 : tension }
        } when: { model in
            try expectThrowsError(
                when: try Self.schedule(
                    of: [.init(try .init(of: .nitrogen, halfTime: .init(5), tension: .init(4)))],
                    from: depth,
                    using: model),
                then: .range(.upperBound(1000, 999), Self.callSite)) { error in
                    #expect(error.localizationValue == "dive.kit.error.range.upper.bound")
                }
        }
    }

    @Test
    func rejectsNegativeModelResult() async throws {
        try await given {
            Tissue.Loading { _, _, _, _ in -1 }
        } when: { model in
            try expectThrowsError(
                when: try Self.schedule(from: 30, using: model),
                then: .negative(.partialPressure(-1), Self.callSite)) { error in
                    #expect(error.localizationValue == "dive.kit.error.negative.partial.pressure")
                }
        }
    }

    @Test
    func rejectsNaNModelResult() async throws {
        try await given {
            Tissue.Loading { _, _, _, _ in .nan }
        } when: { model in
            expectThrowsNaNUpperBound(when: try Self.schedule(from: 30, using: model), callSite: Self.callSite)
        }
    }
}

private extension BuhlmannScheduleErrorTests {
    static let infinite: Error = .range(.upperBound(.infinity, .greatestFiniteMagnitude), callSite)

    static func compartments() throws -> [Tissue.Compartment] {
        try Buhlmann.Table.zhl16c.compartments(nitrogen: .init(0.74))
    }

    static func switches(at depths: [Double]) -> [Depth: Blend<Blended>] {
        .init(uniqueKeysWithValues: depths.map { (.init($0), .air) })
    }

    static func configuration(increase: Double) -> Configuration {
        .init(
            units: .metric,
            water: Water(weight: Water.salt.weight, pressure: { .init(increase: .init(increase, units: $0)) }))
    }

    static func schedule(
        of compartments: [Tissue.Compartment]? = nil,
        from depth: Double,
        switches: [Depth: Blend<Blended>] = [:],
        rate: Rate<Depth> = .init(9),
        waterVapor: Double = 0.06,
        configuration: Configuration = .init(units: .metric, water: .salt),
        using model: Tissue.Loading = .schreiner) throws -> Calculation<DecompressionSchedule> {
            try Buhlmann.Table.zhl16c.schedule(
                of: try compartments ?? Self.compartments(),
                from: .init(depth),
                breathing: .air,
                switches: switches,
                ascent: .init(rate: rate, stopInterval: .init(3), lastStop: .init(3)),
                waterVapor: .init(waterVapor),
                configuration: configuration,
                using: model)
        }
}
