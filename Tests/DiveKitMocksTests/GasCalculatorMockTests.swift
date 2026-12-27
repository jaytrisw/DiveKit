import DiveKit
import DiveKitMocks
import DiveKitTestSupport
import Testing

@Suite("Gas calculator mock", .tags(.mocks, .gasCalculator))
struct GasCalculatorMockTests {
    private let mock = GasCalculatorMock(configuration: .init(units: .metric, water: .salt), unstubbed: .calculates)
    private let calculator = GasCalculator(.metric, water: .salt)

    @Test
    func partialPressureOfFractionalPressure() async throws {
        let blend = try Blend<Blended>.enrichedAir(0.32)
        let fraction = try blend.fractionalPressure(of: Oxygen())
        let otherFraction = try Blend<Blended>.air.fractionalPressure(of: Oxygen())
        try await expectMember(
            of: mock,
            call: { try $0.partialPressure(of: fraction, at: 30) },
            results: (
                calculated: try calculator.partialPressure(of: fraction, at: 30),
                given: .mock(9, configuration: mock.configuration)),
            for: { $0.partialPressure(of: .value(fraction), at: .value(30)) },
            matching: { $0.partialPressure(of: .value(fraction), at: .value(30)) },
            butNot: [
                { $0.partialPressure(of: .value(otherFraction), at: .any) },
                { $0.partialPressure(of: .any, at: .value(31)) }
            ])
    }

    @Test
    func bestBlend() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.bestBlend(for: 30, partialPressure: 1.4) },
            results: (
                calculated: try calculator.bestBlend(for: 30, partialPressure: 1.4),
                given: .mock(.air, configuration: mock.configuration)),
            for: { $0.bestBlend(for: .value(30), partialPressure: .value(1.4)) },
            matching: { $0.bestBlend(for: .value(30), partialPressure: .value(1.4)) },
            butNot: [
                { $0.bestBlend(for: .value(31), partialPressure: .any) },
                { $0.bestBlend(for: .any, partialPressure: .value(1.6)) }
            ])
    }

    @Test
    func equivalentAirDepth() async throws {
        let blend = try Blend<Blended>.enrichedAir(0.32)
        try await expectMember(
            of: mock,
            call: { try $0.equivalentAirDepth(for: 30, with: blend) },
            results: (
                calculated: try calculator.equivalentAirDepth(for: 30, with: blend),
                given: .mock(-1, unit: .meters, configuration: mock.configuration)),
            for: { $0.equivalentAirDepth(for: .value(30), with: .value(blend)) },
            matching: { $0.equivalentAirDepth(for: .value(30), with: .value(blend)) },
            butNot: [
                { $0.equivalentAirDepth(for: .value(31), with: .any) },
                { $0.equivalentAirDepth(for: .any, with: .value(.air)) }
            ])
    }

    @Test
    func maximumOperatingDepth() async throws {
        let blend = try Blend<Blended>.enrichedAir(0.32)
        try await expectMember(
            of: mock,
            call: { try $0.maximumOperatingDepth(for: 1.4, in: blend) },
            results: (
                calculated: try calculator.maximumOperatingDepth(for: 1.4, in: blend),
                given: .mock(-1, unit: .meters, configuration: mock.configuration)),
            for: { $0.maximumOperatingDepth(for: .value(1.4), in: .value(blend)) },
            matching: { $0.maximumOperatingDepth(for: .value(1.4), in: .value(blend)) },
            butNot: [
                { $0.maximumOperatingDepth(for: .value(1.6), in: .any) },
                { $0.maximumOperatingDepth(for: .any, in: .value(.air)) }
            ])
    }

    @Test
    func partialPressureOfGasInBlend() async throws {
        let blend = try Blend<Blended>.enrichedAir(0.32)
        try await expectMember(
            of: mock,
            call: { try $0.partialPressure(of: Oxygen(), in: blend, at: 30) },
            results: (
                calculated: try calculator.partialPressure(of: Oxygen(), in: blend, at: 30),
                given: .mock(9, configuration: mock.configuration)),
            for: { $0.partialPressure(of: .value(Oxygen()), in: .value(blend), at: .value(30)) },
            matching: { $0.partialPressure(of: .value(Oxygen()), in: .value(blend), at: .value(30)) },
            butNot: [
                { $0.partialPressure(of: .any, in: .value(.air), at: .any) },
                { $0.partialPressure(of: .any, in: .any, at: .value(31)) }
            ])
    }

    @Test
    func partialPressureIsSeparateForEachGas() async throws {
        try await given {
            mock
        } when: { mock in
            given(mock).partialPressure(of: .value(Oxygen()), in: .any, at: .any).willReturn(.mock(9, configuration: mock.configuration))
            return try mock.partialPressure(of: Nitrogen(), in: .air, at: 30)
        } then: { mock, result in
            try #expect(result == calculator.partialPressure(of: Nitrogen(), in: .air, at: 30))
            verify(mock)
                .partialPressure(of: .value(Nitrogen()), in: .any, at: .any).called(.once)
                .partialPressure(of: Mock.Parameter<Oxygen>.any, in: .any, at: .any).called(.never)
        }
    }

    @Test
    func surfaceAirConsumptionFromStartToEnd() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.surfaceAirConsumption(at: 30, for: 20, start: 200, end: 100) },
            results: (
                calculated: try calculator.surfaceAirConsumption(at: 30, for: 20, start: 200, end: 100),
                given: .mock(-1, unit: .perMinute(.bar), configuration: mock.configuration)),
            for: { $0.surfaceAirConsumption(at: .value(30), for: .value(20), start: .value(200), end: .value(100)) },
            matching: { $0.surfaceAirConsumption(at: .value(30), for: .value(20), start: .value(200), end: .value(100)) },
            butNot: [
                { $0.surfaceAirConsumption(at: .value(20), for: .any, start: .any, end: .any) },
                { $0.surfaceAirConsumption(at: .any, for: .value(30), start: .any, end: .any) },
                { $0.surfaceAirConsumption(at: .any, for: .any, start: .value(100), end: .any) },
                { $0.surfaceAirConsumption(at: .any, for: .any, start: .any, end: .value(200)) }
            ])
    }

    @Test
    func surfaceAirConsumptionFromGasConsumed() async throws {
        try await expectMember(
            of: mock,
            call: { try $0.surfaceAirConsumption(at: 30, for: 20, consuming: 100) },
            results: (
                calculated: try calculator.surfaceAirConsumption(at: 30, for: 20, consuming: 100),
                given: .mock(-1, unit: .perMinute(.bar), configuration: mock.configuration)),
            for: { $0.surfaceAirConsumption(at: .value(30), for: .value(20), consuming: .value(100)) },
            matching: { $0.surfaceAirConsumption(at: .value(30), for: .value(20), consuming: .value(100)) },
            butNot: [
                { $0.surfaceAirConsumption(at: .value(20), for: .any, consuming: .any) },
                { $0.surfaceAirConsumption(at: .any, for: .value(30), consuming: .any) },
                { $0.surfaceAirConsumption(at: .any, for: .any, consuming: .value(50)) }
            ])
    }

    @Test
    func respiratoryMinuteVolume() async throws {
        let blend = try Blend<Blended>.enrichedAir(0.32)
        let tank = Tank(blend: .air, size: .init(volume: 12, ratedPressure: 232, unit: .liters))
        let otherTank = Tank(blend: blend, size: tank.size)
        try await expectMember(
            of: mock,
            call: { try $0.respiratoryMinuteVolume(at: 30, for: 20, consuming: 100, with: tank) },
            results: (
                calculated: try calculator.respiratoryMinuteVolume(at: 30, for: 20, consuming: 100, with: tank),
                given: .mock(-1, unit: .perMinute(.liters), configuration: mock.configuration)),
            for: { $0.respiratoryMinuteVolume(at: .value(30), for: .value(20), consuming: .value(100), with: .value(tank)) },
            matching: { $0.respiratoryMinuteVolume(at: .value(30), for: .value(20), consuming: .value(100), with: .value(tank)) },
            butNot: [
                { $0.respiratoryMinuteVolume(at: .value(20), for: .any, consuming: .any, with: .any) },
                { $0.respiratoryMinuteVolume(at: .any, for: .value(30), consuming: .any, with: .any) },
                { $0.respiratoryMinuteVolume(at: .any, for: .any, consuming: .value(50), with: .any) },
                { $0.respiratoryMinuteVolume(at: .any, for: .any, consuming: .any, with: .value(otherTank)) }
            ])
    }

    // MARK: Conveniences

    /// The conveniences for unblended gas call the mock with the validated blend.
    @Test
    func conveniencesForUnblendedGasCallTheMock() async throws {
        let blend = try Blend<Blended>.enrichedAir(0.32)
        try await given {
            (mock: mock, blend: try Blend<Unblended>().adding(.oxygen, pressure: 0.32).filling(with: .nitrogen))
        } when: { input in
            given(input.mock)
                .partialPressure(of: .value(Oxygen()), in: .any, at: .any).willReturn(.mock(9, configuration: mock.configuration))
                .equivalentAirDepth(for: .any, with: .any).willReturn(.mock(-1, unit: .meters, configuration: mock.configuration))
            return (
                pressure: try input.mock.partialPressure(of: Oxygen(), blending: input.blend, at: 30),
                depth: try input.mock.equivalentAirDepth(for: 30, with: input.blend))
        } then: { input, result in
            #expect(result.pressure.result == 9)
            #expect(result.depth.result.value == -1)
            verify(input.mock)
                .partialPressure(of: .value(Oxygen()), in: .value(blend), at: .value(30)).called(.once)
                .equivalentAirDepth(for: .value(30), with: .value(blend)).called(.once)
        }
    }

    @Test
    func surfaceAirConsumptionFromGasConsumedCallsTheMockThroughTheProtocol() async throws {
        try await given {
            mock
        } when: { mock in
            given(mock)
                .surfaceAirConsumption(at: .any, for: .any, consuming: .any)
                .willReturn(.mock(-1, unit: .perMinute(.bar), configuration: mock.configuration))
            let calculator: any GasCalculating = mock
            return try calculator.surfaceAirConsumption(at: 30, for: 20, consuming: 100)
        } then: { mock, calculation in
            #expect(calculation.result.value == -1)
            verify(mock).surfaceAirConsumption(at: .any, for: .any, consuming: .any).called(.once)
        }
    }
}
