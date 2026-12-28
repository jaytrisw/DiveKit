import DiveKit
import DiveKitMocks
import DiveKitTestSupport
import Testing

/// The two methods that validate a blend and forward it log only an invalid
/// blend, because a client's own calculator does not log what it returns.
@Suite("Gas calculator mock logging", .tags(.mocks, .logging, .gasCalculator))
struct GasCalculatorMockLoggingTests {
    @Test
    func stubbedForwardingCallsLogOnlyAnInvalidBlend() async throws {
        try await given {
            GasCalculatorMock(.metric, water: .salt)
        } when: { mock in
            given(mock)
                .partialPressure(of: .value(Oxygen()), in: .any, at: .any)
                .willReturn(.mock(9, configuration: mock.configuration))
                .equivalentAirDepth(for: .any, with: .any)
                .willReturn(.mock(9, unit: .meters, configuration: mock.configuration))
            return (
                valid: Self.entries(using: mock, blend: try Self.blend(oxygen: 0.21)),
                invalid: Self.entries(using: mock, blend: try Self.blend(oxygen: 0.2)))
        } then: { _, entries in
            #expect(entries.valid.isEmpty)
            #expect(entries.invalid.map(\.level) == [.error, .error])
            #expect(entries.invalid.map(\.callSite) == [
                .mock("GasCalculatorMock.partialPressure(of:blending:at:)"),
                .mock("GasCalculatorMock.equivalentAirDepth(for:with:)")
            ])
        }
    }

    private static func blend(oxygen: Double) throws -> Blend<Unblended> {
        try Blend<Unblended>().adding(.oxygen, pressure: oxygen).adding(.nitrogen, pressure: 0.79)
    }

    private static func entries(using mock: GasCalculatorMock, blend: Blend<Unblended>) -> [Log.Entry] {
        let recorder = LogRecorder()
        Log.standard.withMode(.enabled(recorder)) {
            _ = try? mock.partialPressure(of: Oxygen(), blending: blend, at: 30)
            _ = try? mock.equivalentAirDepth(for: 30, with: blend)
        }
        return recorder.entries
    }
}
