import DiveKit
import DiveKitMocks
import Testing
@testable import DiveApp

struct DivePlannerTests {
    let mock = GasCalculatorMock(.metric, water: .salt)

    @Test
    func gasIsTooDeepBelowItsLimit() {
        given(mock)
            .maximumOperatingDepth(for: .any, in: .any)
            .willReturn(.mock(30, unit: .meters, configuration: mock.configuration))

        let planner = DivePlanner(calculator: mock)

        #expect(planner.check(.air, at: 30) == .suitable)
        #expect(planner.check(.air, at: 31) == .tooDeep)
    }

    @Test
    func gasIsCheckedAgainstTheOxygenLimit() throws {
        let nitrox32 = try Blend.enrichedAir(0.32)
        given(mock)
            .maximumOperatingDepth(for: .any, in: .any)
            .willReturn(.mock(30, unit: .meters, configuration: mock.configuration))

        _ = DivePlanner(calculator: mock).check(nitrox32, at: 30)

        verify(mock)
            .maximumOperatingDepth(for: .value(1.4), in: .value(nitrox32))
            .called(.once)

        let calls = verify(mock).maximumOperatingDepth(for: .any, in: .any).calls
        let call = try #require(calls.first)

        #expect(call.input.partialPressure == 1.4)
        #expect(call.input.blend == nitrox32)
        #expect(try call.output.get().result.value == 30)
    }

    @Test
    func failedCalculationIsReported() {
        let error: DiveKit.Error = .negative(.depth(-1), .mock())
        given(mock)
            .maximumOperatingDepth(for: .any, in: .any)
            .willThrow(error)
            .maximumOperatingDepth(for: .any, in: .any)
            .willReturn(.mock(30, unit: .meters, configuration: mock.configuration))

        let planner = DivePlanner(calculator: mock)

        #expect(planner.check(.air, at: 30) == .failed(error))
        #expect(planner.check(.air, at: 30) == .suitable)
    }

    @Test
    func nitrox32IsSuitableAtThirtyMeters() throws {
        let mock = GasCalculatorMock(
            configuration: Configuration(units: .metric, water: .salt),
            unstubbed: .calculates)
        let planner = DivePlanner(calculator: mock)

        #expect(planner.check(try .enrichedAir(0.32), at: 30) == .suitable)
        verify(mock).maximumOperatingDepth(for: .any, in: .any).called(.once)
    }
}
