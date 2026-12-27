import DiveKit
import DiveKitCore

/// A mock of a buoyancy calculator that records its calls.
///
/// ```swift
/// let mock = BuoyancyCalculatorMock(.metric, water: .salt)
///
/// given(mock)
///     .buoyancy(of: .any)
///     .willReturn(.mock(.neutral, configuration: mock.configuration))
/// ```
///
/// A call that matches none of the given results fails the test, and returns
/// what `BuoyancyCalculator` calculates. Use ``Mock/Unstubbed/calculates`` to
/// allow such calls.
///
/// - Since: 1.0.0
public final class BuoyancyCalculatorMock: ConfigurationProviding, Mocking {
    /// The configuration passed to the mock.
    ///
    /// - Since: 1.0.0
    public let configuration: Configuration

    private let calculator: BuoyancyCalculator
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

public extension BuoyancyCalculatorMock {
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

extension BuoyancyCalculatorMock: BuoyancyCalculating {
    /// Records a call and returns the result given for it.
    ///
    /// - Parameter object: The object.
    /// - Returns: The given result, or what `BuoyancyCalculator` returns.
    /// - Throws: The given error, or what `BuoyancyCalculator` throws.
    /// - Since: 1.0.0
    public func buoyancy(
        of object: Object) throws(DiveKit.Error) -> Calculation<Buoyancy> {
            try recorder.record(object) { () throws(DiveKit.Error) in
                try calculator.buoyancy(of: object)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - weight: The object's weight.
    ///   - volume: The object's displaced volume.
    /// - Returns: The given result, or what `BuoyancyCalculator` returns.
    /// - Throws: The given error, or what `BuoyancyCalculator` throws.
    /// - Since: 1.0.0
    public func buoyancyOfObject(
        weighing weight: Mass,
        andDisplacing volume: Volume) throws(DiveKit.Error) -> Calculation<Buoyancy> {
            try recorder.record((weight: weight, volume: volume)) { () throws(DiveKit.Error) in
                try calculator.buoyancyOfObject(weighing: weight, andDisplacing: volume)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - weight: The object's weight.
    ///   - buoyancy: The object's buoyancy.
    /// - Returns: The given result, or what `BuoyancyCalculator` returns.
    /// - Throws: The given error, or what `BuoyancyCalculator` throws.
    /// - Since: 1.0.0
    public func volumeOfObject(
        weighing weight: Mass,
        with buoyancy: Buoyancy) throws(DiveKit.Error) -> Calculation<DecimalResult<Volume>> {
            try recorder.record((weight: weight, buoyancy: buoyancy)) { () throws(DiveKit.Error) in
                try calculator.volumeOfObject(weighing: weight, with: buoyancy)
            }
        }
}
