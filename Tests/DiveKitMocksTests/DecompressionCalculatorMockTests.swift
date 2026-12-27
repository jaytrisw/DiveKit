@_spi(Experimental) import DiveKit
@_spi(Experimental) import DiveKitMocks
import DiveKitTestSupport
import Testing

@Suite("Decompression calculator mock", .tags(.mocks, .technicalDiving, .buhlmannCalculator))
struct DecompressionCalculatorMockTests {
    private let mock = DecompressionCalculatorMock(configuration: .init(units: .metric, water: .salt), unstubbed: .calculates)
    private let calculator = BuhlmannCalculator(.metric, water: .salt)
    private let profile: [DiveSegment]
    private let surface: BuhlmannCalculator.Tissues
    private let loaded: BuhlmannCalculator.Tissues

    init() throws {
        profile = [
            try DiveSegment(start: 0, end: 40, duration: 2, blend: .air),
            try DiveSegment(start: 40, end: 40, duration: 25, blend: .air)
        ]
        surface = try calculator.surfaceTissues()
        loaded = try calculator.loaded(surface, through: profile)
    }

    @Test
    func surfaceTissues() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.surfaceTissues() },
            results: (
                calculated: surface,
                given: loaded),
            for: { $0.surfaceTissues() },
            matching: { $0.surfaceTissues() },
            butNot: [])
    }

    @Test
    func loadedTissues() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.loaded(surface, through: profile) },
            results: (
                calculated: loaded,
                given: surface),
            for: { $0.loaded(.value(surface), through: .value(profile)) },
            matching: { $0.loaded(.value(surface), through: .value(profile)) },
            butNot: [
                { $0.loaded(.value(loaded), through: .any) },
                { $0.loaded(.any, through: .value([])) }
            ])
    }

    @Test
    func ceiling() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.ceiling(of: loaded) },
            results: (
                calculated: try calculator.ceiling(of: loaded),
                given: .mock(-1, unit: .meters, configuration: mock.configuration)),
            for: { $0.ceiling(of: .value(loaded)) },
            matching: { $0.ceiling(of: .value(loaded)) },
            butNot: [{ $0.ceiling(of: .value(surface)) }])
    }

    @Test
    func noDecompressionLimit() async throws {
        let blend = try Blend<Blended>.enrichedAir(0.32)
        try await expectMember(
            of: mock,
            call: { try $0.noDecompressionLimit(of: surface, at: 30, breathing: blend) },
            results: (
                calculated: try calculator.noDecompressionLimit(of: surface, at: 30, breathing: blend),
                given: .mock(.unlimited, configuration: mock.configuration)),
            for: { $0.noDecompressionLimit(of: .value(surface), at: .value(30), breathing: .value(blend)) },
            matching: { $0.noDecompressionLimit(of: .value(surface), at: .value(30), breathing: .value(blend)) },
            butNot: [
                { $0.noDecompressionLimit(of: .value(loaded), at: .any, breathing: .any) },
                { $0.noDecompressionLimit(of: .any, at: .value(31), breathing: .any) },
                { $0.noDecompressionLimit(of: .any, at: .any, breathing: .value(.air)) }
            ])
    }

    @Test
    func schedule() async throws {
        let decompressionGas = try Blend<Blended>.enrichedAir(0.5)
        try await expectMember(
            of: mock,
            call: { try $0.schedule(of: loaded, from: 40, breathing: .air, switchingTo: [decompressionGas]) },
            results: (
                calculated: try calculator.schedule(of: loaded, from: 40, breathing: .air, switchingTo: [decompressionGas]),
                given: .mock(.mock(profile), configuration: mock.configuration)),
            for: { $0.schedule(of: .value(loaded), from: .value(40), breathing: .value(.air), switchingTo: .value([decompressionGas])) },
            matching: { $0.schedule(of: .value(loaded), from: .value(40), breathing: .value(.air), switchingTo: .value([decompressionGas])) },
            butNot: [
                { $0.schedule(of: .value(surface), from: .any, breathing: .any, switchingTo: .any) },
                { $0.schedule(of: .any, from: .value(30), breathing: .any, switchingTo: .any) },
                { $0.schedule(of: .any, from: .any, breathing: .value(decompressionGas), switchingTo: .any) },
                { $0.schedule(of: .any, from: .any, breathing: .any, switchingTo: .value([])) }
            ])
    }

    @Test
    func scheduleHoldsTheGivenSegments() async {
        await given {
            profile
        } when: { profile in
            DecompressionSchedule.mock(profile)
        } then: { profile, schedule in
            #expect(schedule.segments == profile)
        }
    }
}
