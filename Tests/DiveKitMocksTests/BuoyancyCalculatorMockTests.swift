import DiveKit
import DiveKitMocks
import DiveKitTestSupport
import Testing

@Suite("Buoyancy calculator mock", .tags(.mocks, .buoyancyCalculator))
struct BuoyancyCalculatorMockTests {
    private let mock = BuoyancyCalculatorMock(configuration: .init(units: .metric, water: .salt), unstubbed: .calculates)
    private let calculator = BuoyancyCalculator(.metric, water: .salt)

    @Test
    func buoyancy() async throws {
        let object = Object(weight: 100, volume: 50)
        try await expectMember(
            of: mock,
            call: { try $0.buoyancy(of: object) },
            results: (
                calculated: try calculator.buoyancy(of: object),
                given: .mock(.neutral, configuration: mock.configuration)),
            for: { $0.buoyancy(of: .value(object)) },
            matching: { $0.buoyancy(of: .value(object)) },
            butNot: [{ $0.buoyancy(of: .value(Object(weight: 50, volume: 100))) }])
    }

    @Test
    func buoyancyOfObject() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.buoyancyOfObject(weighing: 100, andDisplacing: 50) },
            results: (
                calculated: try calculator.buoyancyOfObject(weighing: 100, andDisplacing: 50),
                given: .mock(.neutral, configuration: mock.configuration)),
            for: { $0.buoyancyOfObject(weighing: .value(100), andDisplacing: .value(50)) },
            matching: { $0.buoyancyOfObject(weighing: .value(100), andDisplacing: .value(50)) },
            butNot: [
                { $0.buoyancyOfObject(weighing: .value(50), andDisplacing: .any) },
                { $0.buoyancyOfObject(weighing: .any, andDisplacing: .value(100)) }
            ])
    }

    @Test
    func volumeOfObject() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.volumeOfObject(weighing: 100, with: .neutral) },
            results: (
                calculated: try calculator.volumeOfObject(weighing: 100, with: .neutral),
                given: .mock(-1, unit: .liters, configuration: mock.configuration)),
            for: { $0.volumeOfObject(weighing: .value(100), with: .value(.neutral)) },
            matching: { $0.volumeOfObject(weighing: .value(100), with: .value(.neutral)) },
            butNot: [
                { $0.volumeOfObject(weighing: .value(50), with: .any) },
                { $0.volumeOfObject(weighing: .any, with: .value(.positive(1))) }
            ])
    }
}
