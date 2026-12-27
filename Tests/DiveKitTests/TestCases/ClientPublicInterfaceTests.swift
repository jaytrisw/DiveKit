import DiveKit
import DiveKitTestSupport
import Testing

/// Public API that uses DiveKit types, as a client package would declare it.
///
/// This file compiles only while `import DiveKit` is enough to do that, so don't
/// add `@testable`, `@_spi`, or an import of one of DiveKit's underlying modules.
public enum ClientPlanner {
    /// Uses types and conformances from DiveKitCore.
    public static func maximumOperatingDepth(
        of blend: Blend<Blended>,
        using calculator: any GasCalculating) throws -> Calculation<DecimalResult<Depth>> {
            try calculator.maximumOperatingDepth(for: 1.4, in: blend)
        }

    /// Uses the `Comparable` conformance from DiveKitInternal.
    public static func contains(_ depth: Depth, in range: ClosedRange<Depth>) -> Bool {
        range.contains(depth)
    }

    /// Uses a type and a conformance from DiveKitLocalization.
    public static func style(for unit: Depth.Unit) -> DecimalUnitFormatStyle<Depth> {
        .depth(unit, style: .short)
    }
}

@Suite("Client public interface", .tags(.gasCalculator, .localization))
struct ClientPublicInterfaceTests {
    @Test
    func clientPublicAPICanUseDiveKitTypes() async throws {
        try await withTestLocalization {
            try await given {
                GasCalculator(configuration: .init(units: .metric, water: .salt))
            } when: { calculator in
                try ClientPlanner.maximumOperatingDepth(of: .enrichedAir(0.32), using: calculator).result
            } then: { _, result in
                #expect(result.value.isApproximately(33.75))
                #expect(ClientPlanner.contains(Depth(result.value), in: 30...40))
                #expect(Depth(30).formatted(ClientPlanner.style(for: result.unit)) == "30 m")
            }
        }
    }
}
