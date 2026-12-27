import Foundation
import Testing
@testable import DiveKit
import DiveKitTestSupport

/// The conveniences DiveKit gives to a client's own `GasCalculating` type.
@Suite("Gas calculating conformance", .tags(.gasCalculator, .error))
struct GasCalculatingConformanceTests {
    @Test
    func surfaceAirConsumptionNamesTheConformingType() async throws {
        try await given {
            ClientCalculator(.metric, water: .salt)
        } when: { sut in
            Result { try sut.surfaceAirConsumption(at: -10, for: 10, consuming: 50) }
        } then: { _, result in
            try expectThrowsError(
                when: result.get(),
                then: .negative(Depth(-10), "ClientCalculator.surfaceAirConsumption(at:for:consuming:)")) {
                    #expect($0.localizationValue == "dive.kit.error.negative.depth")
                }
        }
    }

    @Test
    func partialPressureNamesTheConformingType() async throws {
        try await given {
            (sut: ClientCalculator(.metric, water: .salt), blend: try Blend<Unblended>().adding(.oxygen, pressure: 0.21))
        } when: { input in
            Result { try input.sut.partialPressure(of: Oxygen(), blending: input.blend, at: 10) }
        } then: { input, result in
            try expectThrowsError(
                when: result.get(),
                then: .blend(.totalPressure(0.21, input.blend), "ClientCalculator.partialPressure(of:blending:at:)")) {
                    #expect($0.localizationValue == "dive.kit.error.blend.total.pressure")
                }
        }
    }

    @Test
    func callSiteNamesTheTypeOfAnInstanceWhoseDescriptionIsItsAddress() async {
        final class Client: NSObject {}

        await given {
            Client()
        } when: { client in
            CallSite.from(client, function: "calculate()")
        } then: { _, callSite in
            #expect(callSite == "Client.calculate()")
            #expect(callSite == .from(Client.self, function: "calculate()"))
        }
    }
}

/// A value type that stores a configuration, so its own description holds the
/// water model's closures.
private struct ClientCalculator: GasCalculating, ConfigurationProviding {
    let configuration: Configuration

    private var calculator: GasCalculator { .init(configuration: configuration) }

    func partialPressure<Gas: GasRepresentable>(
        of fractionalPressure: FractionalPressure<Gas>,
        at depth: Depth) throws(DiveKit.Error) -> Calculation<PartialPressure<Gas>> {
            try calculator.partialPressure(of: fractionalPressure, at: depth)
        }

    func partialPressure<Gas: GasRepresentable>(
        of gas: Gas,
        in blend: Blend<Blended>,
        at depth: Depth) throws(DiveKit.Error) -> Calculation<PartialPressure<Gas>> {
            try calculator.partialPressure(of: gas, in: blend, at: depth)
        }

    func bestBlend(
        for depth: Depth,
        partialPressure: PartialPressure<Oxygen>) throws(DiveKit.Error) -> Calculation<Blend<Blended>> {
            try calculator.bestBlend(for: depth, partialPressure: partialPressure)
        }

    func equivalentAirDepth(
        for depth: Depth,
        with blend: Blend<Blended>) throws(DiveKit.Error) -> Calculation<DecimalResult<Depth>> {
            try calculator.equivalentAirDepth(for: depth, with: blend)
        }

    func maximumOperatingDepth(
        for partialPressure: PartialPressure<Oxygen>,
        in blend: Blend<Blended>) throws(DiveKit.Error) -> Calculation<DecimalResult<Depth>> {
            try calculator.maximumOperatingDepth(for: partialPressure, in: blend)
        }

    func surfaceAirConsumption(
        at depth: Depth,
        for minutes: Minutes,
        start startGas: Pressure,
        end endGas: Pressure) throws(DiveKit.Error) -> Calculation<DecimalResult<Rate<Pressure>>> {
            try calculator.surfaceAirConsumption(at: depth, for: minutes, start: startGas, end: endGas)
        }

    func respiratoryMinuteVolume(
        at depth: Depth,
        for minutes: Minutes,
        consuming gasConsumed: Pressure,
        with tank: Tank) throws(DiveKit.Error) -> Calculation<DecimalResult<Rate<Volume>>> {
            try calculator.respiratoryMinuteVolume(at: depth, for: minutes, consuming: gasConsumed, with: tank)
        }
}
