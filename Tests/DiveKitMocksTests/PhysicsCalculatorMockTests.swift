import DiveKit
import DiveKitMocks
import DiveKitTestSupport
import Testing

@Suite("Physics calculator mock", .tags(.mocks, .physicsCalculator))
struct PhysicsCalculatorMockTests {
    private let mock = PhysicsCalculatorMock(configuration: .init(units: .metric, water: .salt), unstubbed: .calculates)
    private let calculator = PhysicsCalculator(.metric, water: .salt)

    @Test
    func gaugePressure() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.gaugePressure(at: 30) },
            results: (
                calculated: try calculator.gaugePressure(at: 30),
                given: .mock(-1, unit: .atmospheres, configuration: mock.configuration)),
            for: { $0.gaugePressure(at: .value(30)) },
            matching: { $0.gaugePressure(at: .value(30)) },
            butNot: [{ $0.gaugePressure(at: .value(31)) }])
    }

    @Test
    func airVolumeFromSurface() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.airVolumeFromSurface(to: 30, with: 12) },
            results: (
                calculated: try calculator.airVolumeFromSurface(to: 30, with: 12),
                given: .mock(-1, unit: .liters, configuration: mock.configuration)),
            for: { $0.airVolumeFromSurface(to: .value(30), with: .value(12)) },
            matching: { $0.airVolumeFromSurface(to: .value(30), with: .value(12)) },
            butNot: [
                { $0.airVolumeFromSurface(to: .value(31), with: .any) },
                { $0.airVolumeFromSurface(to: .any, with: .value(13)) }
            ])
    }

    @Test
    func airVolumeToSurface() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.airVolumeToSurface(from: 30, with: 12) },
            results: (
                calculated: try calculator.airVolumeToSurface(from: 30, with: 12),
                given: .mock(-1, unit: .liters, configuration: mock.configuration)),
            for: { $0.airVolumeToSurface(from: .value(30), with: .value(12)) },
            matching: { $0.airVolumeToSurface(from: .value(30), with: .value(12)) },
            butNot: [
                { $0.airVolumeToSurface(from: .value(31), with: .any) },
                { $0.airVolumeToSurface(from: .any, with: .value(13)) }
            ])
    }

    @Test
    func atmospheresAbsolute() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.atmospheresAbsolute(at: 30) },
            results: (
                calculated: try calculator.atmospheresAbsolute(at: 30),
                given: .mock(-1, unit: .atmospheres, configuration: mock.configuration)),
            for: { $0.atmospheresAbsolute(at: .value(30)) },
            matching: { $0.atmospheresAbsolute(at: .value(30)) },
            butNot: [{ $0.atmospheresAbsolute(at: .value(31)) }])
    }

    @Test
    func pressureChange() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.pressureChange(from: 10, to: 30) },
            results: (
                calculated: try calculator.pressureChange(from: 10, to: 30),
                given: .mock(-1, unit: .atmospheres, configuration: mock.configuration)),
            for: { $0.pressureChange(from: .value(10), to: .value(30)) },
            matching: { $0.pressureChange(from: .value(10), to: .value(30)) },
            butNot: [
                { $0.pressureChange(from: .value(30), to: .any) },
                { $0.pressureChange(from: .any, to: .value(10)) }
            ])
    }
}
