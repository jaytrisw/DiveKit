import Testing
@_spi(Experimental) import DiveKit
import DiveKitTestSupport

/// Uses only what a client of `@_spi(Experimental) import DiveKit` can name.
@Suite("Oxygen exposure public interface", .tags(.technicalDiving, .gasCalculator, .oxygenExposure))
struct GasCalculatorOxygenExposurePublicInterfaceTests {
    @Test
    func exposureCanBeCalculatedAndReadThroughDiveKit() async throws {
        try await given {
            GasCalculator(configuration: .init(units: .metric, water: .salt))
        } when: { (calculator: GasCalculator) throws -> OxygenExposure in
            try calculator.oxygenExposure(through: [
                try DiveSegment(start: .init(6), end: .init(6), duration: .init(9), blend: .enrichedAir(1))
            ]).result
        } then: { _, exposure in
            #expect(exposure.toxicityUnits > 0)
            switch exposure.centralNervousSystem {
            case let .fraction(fraction): #expect(fraction.isApproximately(0.2))
            case let .undefined(segment): Issue.record("Undefined at \(segment.start.value) m.")
            }
        }
    }

    @Test
    func modelsCanBeCreatedAndChangedThroughDiveKit() async throws {
        try await given {
            var model = OxygenExposure.Model(
                toxicityUnits: { accumulated, _, duration in accumulated + duration },
                centralNervousSystem: { _, _, _ in nil })
            model.centralNervousSystem = { accumulated, _, duration in accumulated + duration / 10 }
            return model
        } when: { (model: OxygenExposure.Model) throws -> OxygenExposure in
            try GasCalculator(configuration: .init(units: .metric, water: .salt)).oxygenExposure(
                through: [try DiveSegment(start: .init(30), end: .init(30), duration: .init(5), blend: .air)],
                using: model).result
        } then: { _, exposure in
            #expect(exposure.toxicityUnits == 5)
            #expect(exposure.centralNervousSystem == .fraction(0.5))
        }
    }
}
