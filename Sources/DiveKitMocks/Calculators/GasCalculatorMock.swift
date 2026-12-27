import DiveKit
import DiveKitCore

/// A mock of a gas calculator that records its calls.
///
/// ```swift
/// let mock = GasCalculatorMock(.metric, water: .salt)
///
/// given(mock)
///     .maximumOperatingDepth(for: .value(1.4), in: .any)
///     .willReturn(.mock(12, unit: .meters, configuration: mock.configuration))
/// ```
///
/// A call that matches none of the given results fails the test, and returns
/// what `GasCalculator` calculates. Use ``Mock/Unstubbed/calculates`` to
/// allow such calls.
///
/// `oxygenExposure(through:using:)` and `equivalentNarcoticDepth` belong to
/// `GasCalculator` rather than `GasCalculating`, so this mock has neither.
///
/// - Since: 1.0.0
public final class GasCalculatorMock: ConfigurationProviding, Mocking {
    /// The configuration passed to the mock.
    ///
    /// - Since: 1.0.0
    public let configuration: Configuration

    private let calculator: GasCalculator
    private let recorder: Mock.Recorder

    /// Creates a mock that fails the test when a call has no given result.
    ///
    /// - Parameter configuration: The configuration of the mock.
    /// - Since: 1.0.0
    public convenience init(configuration: Configuration) {
        self.init(configuration: configuration, unstubbed: .fails)
    }

    /// Creates a mock.
    ///
    /// - Parameters:
    ///   - configuration: The configuration of the mock.
    ///   - unstubbed: What the mock does when a call has no given result.
    /// - Since: 1.0.0
    public init(configuration: Configuration, unstubbed: Mock.Unstubbed) {
        self.configuration = configuration
        calculator = .init(configuration: configuration)
        recorder = .init(unstubbed: unstubbed)
    }
}

public extension GasCalculatorMock {
    /// The members that can be given a result. Prefer ``given(_:)``.
    ///
    /// - Since: 1.0.0
    var stubs: Members<Mock.Stubbing> {
        .init(recorder: recorder)
    }

    /// The members whose calls can be verified. Prefer ``verify(_:)``.
    ///
    /// - Since: 1.0.0
    var verification: Members<Mock.Verifying> {
        .init(recorder: recorder)
    }
}

extension GasCalculatorMock: GasCalculating {
    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - fractionalPressure: The gas fraction.
    ///   - depth: The depth.
    /// - Returns: The given result, or what `GasCalculator` returns.
    /// - Throws: The given error, or what `GasCalculator` throws.
    /// - Since: 1.0.0
    public func partialPressure<Gas: GasRepresentable>(
        of fractionalPressure: FractionalPressure<Gas>,
        at depth: Depth) throws(DiveKit.Error) -> Calculation<PartialPressure<Gas>> {
            try recorder.record((fractionalPressure: fractionalPressure, depth: depth)) { () throws(DiveKit.Error) in
                try calculator.partialPressure(of: fractionalPressure, at: depth)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - depth: The target depth.
    ///   - partialPressure: The target oxygen partial pressure.
    /// - Returns: The given result, or what `GasCalculator` returns.
    /// - Throws: The given error, or what `GasCalculator` throws.
    /// - Since: 1.0.0
    public func bestBlend(
        for depth: Depth,
        partialPressure: PartialPressure<Oxygen>) throws(DiveKit.Error) -> Calculation<Blend<Blended>> {
            try recorder.record((depth: depth, partialPressure: partialPressure)) { () throws(DiveKit.Error) in
                try calculator.bestBlend(for: depth, partialPressure: partialPressure)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - depth: The actual depth.
    ///   - blend: The validated blend.
    /// - Returns: The given result, or what `GasCalculator` returns.
    /// - Throws: The given error, or what `GasCalculator` throws.
    /// - Since: 1.0.0
    public func equivalentAirDepth(
        for depth: Depth,
        with blend: Blend<Blended>) throws(DiveKit.Error) -> Calculation<DecimalResult<Depth>> {
            try recorder.record((depth: depth, blend: blend)) { () throws(DiveKit.Error) in
                try calculator.equivalentAirDepth(for: depth, with: blend)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - partialPressure: The maximum allowed oxygen partial pressure.
    ///   - blend: The validated blend.
    /// - Returns: The given result, or what `GasCalculator` returns.
    /// - Throws: The given error, or what `GasCalculator` throws.
    /// - Since: 1.0.0
    public func maximumOperatingDepth(
        for partialPressure: PartialPressure<Oxygen>,
        in blend: Blend<Blended>) throws(DiveKit.Error) -> Calculation<DecimalResult<Depth>> {
            try recorder.record((partialPressure: partialPressure, blend: blend)) { () throws(DiveKit.Error) in
                try calculator.maximumOperatingDepth(for: partialPressure, in: blend)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - gas: The gas.
    ///   - blend: The validated blend.
    ///   - depth: The depth.
    /// - Returns: The given result, or what `GasCalculator` returns.
    /// - Throws: The given error, or what `GasCalculator` throws.
    /// - Since: 1.0.0
    public func partialPressure<Gas: GasRepresentable>(
        of gas: Gas,
        in blend: Blend<Blended>,
        at depth: Depth) throws(DiveKit.Error) -> Calculation<PartialPressure<Gas>> {
            try recorder.record(PartialPressureInput(gas: gas, blend: blend, depth: depth)) { () throws(DiveKit.Error) in
                try calculator.partialPressure(of: gas, in: blend, at: depth)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - depth: The depth.
    ///   - minutes: The elapsed time.
    ///   - startGas: The starting tank pressure.
    ///   - endGas: The ending tank pressure.
    /// - Returns: The given result, or what `GasCalculator` returns.
    /// - Throws: The given error, or what `GasCalculator` throws.
    /// - Since: 1.0.0
    public func surfaceAirConsumption(
        at depth: Depth,
        for minutes: Minutes,
        start startGas: Pressure,
        end endGas: Pressure) throws(DiveKit.Error) -> Calculation<DecimalResult<Rate<Pressure>>> {
            try recorder.record(SurfaceAirConsumptionStartEndInput(depth: depth, minutes: minutes, startGas: startGas, endGas: endGas)) { () throws(DiveKit.Error) in
                try calculator.surfaceAirConsumption(at: depth, for: minutes, start: startGas, end: endGas)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - depth: The depth.
    ///   - minutes: The elapsed time.
    ///   - gasConsumed: The consumed tank pressure.
    /// - Returns: The given result, or what `GasCalculator` returns.
    /// - Throws: The given error, or what `GasCalculator` throws.
    /// - Since: 1.0.0
    public func surfaceAirConsumption(
        at depth: Depth,
        for minutes: Minutes,
        consuming gasConsumed: Pressure) throws(DiveKit.Error) -> Calculation<DecimalResult<Rate<Pressure>>> {
            try recorder.record(SurfaceAirConsumptionConsumingInput(depth: depth, minutes: minutes, gasConsumed: gasConsumed)) { () throws(DiveKit.Error) in
                try calculator.surfaceAirConsumption(at: depth, for: minutes, consuming: gasConsumed)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - depth: The depth.
    ///   - minutes: The elapsed time.
    ///   - gasConsumed: The consumed tank pressure.
    ///   - tank: The tank used for the dive.
    /// - Returns: The given result, or what `GasCalculator` returns.
    /// - Throws: The given error, or what `GasCalculator` throws.
    /// - Since: 1.0.0
    public func respiratoryMinuteVolume(
        at depth: Depth,
        for minutes: Minutes,
        consuming gasConsumed: Pressure,
        with tank: Tank) throws(DiveKit.Error) -> Calculation<DecimalResult<Rate<Volume>>> {
            try recorder.record(RespiratoryMinuteVolumeInput(depth: depth, minutes: minutes, gasConsumed: gasConsumed, tank: tank)) { () throws(DiveKit.Error) in
                try calculator.respiratoryMinuteVolume(at: depth, for: minutes, consuming: gasConsumed, with: tank)
            }
        }
}
