@_spi(Experimental) import DiveKit
@_spi(Experimental) import DiveKitMocks
import DiveKitTestSupport
import Testing

@Suite("Oxygen exposure model mock", .tags(.mocks, .technicalDiving, .oxygenExposure))
struct OxygenExposureModelMockTests {
    @Test
    func givenTotalsBecomeTheExposure() async throws {
        try await given {
            (mock: OxygenExposure.Model.Mock(), profile: try Self.profile())
        } when: { input in
            given(input.mock)
                .toxicityUnits(duration: .value(20)).willReturn(7)
                .toxicityUnits(accumulated: .value(7), duration: .value(5)).willReturn(8)
                .centralNervousSystem().willReturn(0.25)
                .centralNervousSystem().willReturn(nil)
            return try GasCalculator(.metric, water: .salt)
                .oxygenExposure(through: input.profile, using: input.mock.model)
                .result
        } then: { input, exposure in
            #expect(exposure.toxicityUnits == 8)
            #expect(exposure.centralNervousSystem == .undefined(input.profile[1]))
            let calls = verify(input.mock).toxicityUnits().calls
            #expect(calls.map(\.input.accumulated) == [0, 7])
            #expect(calls.map(\.input.duration) == [20, 5])
            #expect(calls.map(\.output) == [.success(7), .success(8)])
            #expect(calls.first?.input.oxygen.from.isApproximately(1.28) == true)
            verify(input.mock)
                .toxicityUnits(oxygen: .value(from: 0, to: 0)).called(.never)
                .centralNervousSystem(accumulated: .value(0), duration: .value(20)).called(.once)
                .centralNervousSystem(accumulated: .value(0.25), duration: .value(5)).called(.once)
                .centralNervousSystem(oxygen: .value(from: 0, to: 0)).called(.never)
        }
    }

    @Test
    func unstubbedCallsUseTheOriginal() async throws {
        try await given {
            (mock: OxygenExposure.Model.Mock(unstubbed: .calculates), calculator: GasCalculator(.metric, water: .salt))
        } when: { input in
            try input.calculator.oxygenExposure(through: try Self.profile(), using: input.mock.model)
        } then: { input, calculation in
            try #expect(calculation == input.calculator.oxygenExposure(through: try Self.profile(), using: .baker))
            verify(input.mock).toxicityUnits().called(2).centralNervousSystem().called(2)
        }
    }

    private static func profile() throws -> [DiveSegment] {
        [
            try DiveSegment(start: 30, end: 30, duration: 20, blend: .enrichedAir(0.32)),
            try DiveSegment(start: 30, end: 0, duration: 5, blend: .enrichedAir(0.32))
        ]
    }
}
