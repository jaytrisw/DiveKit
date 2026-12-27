import DiveKit
import DiveKitCore

/// A mock of a physics calculator that records its calls.
///
/// ```swift
/// let mock = PhysicsCalculatorMock(.metric, water: .salt)
///
/// given(mock)
///     .atmospheresAbsolute(at: .any)
///     .willReturn(.mock(4, unit: .atmospheres, configuration: mock.configuration))
/// ```
///
/// A call that matches none of the given results fails the test, and returns
/// what `PhysicsCalculator` calculates. Use ``Mock/Unstubbed/calculates`` to
/// allow such calls.
///
/// - Since: 1.0.0
public final class PhysicsCalculatorMock: ConfigurationProviding, Mocking {
    /// The configuration passed to the mock.
    ///
    /// - Since: 1.0.0
    public let configuration: Configuration

    private let calculator: PhysicsCalculator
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

public extension PhysicsCalculatorMock {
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

extension PhysicsCalculatorMock: PhysicsCalculating {
    /// Records a call and returns the result given for it.
    ///
    /// - Parameter depth: The depth.
    /// - Returns: The given result, or what `PhysicsCalculator` returns.
    /// - Throws: The given error, or what `PhysicsCalculator` throws.
    /// - Since: 1.0.0
    public func gaugePressure(
        at depth: Depth) throws(DiveKit.Error) -> Calculation<DecimalResult<Pressure>> {
            try recorder.record(depth) { () throws(DiveKit.Error) in
                try calculator.gaugePressure(at: depth)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - depth: The target depth.
    ///   - volume: The volume at the surface.
    /// - Returns: The given result, or what `PhysicsCalculator` returns.
    /// - Throws: The given error, or what `PhysicsCalculator` throws.
    /// - Since: 1.0.0
    public func airVolumeFromSurface(
        to depth: Depth,
        with volume: Volume) throws(DiveKit.Error) -> Calculation<DecimalResult<Volume>> {
            try recorder.record((depth: depth, volume: volume)) { () throws(DiveKit.Error) in
                try calculator.airVolumeFromSurface(to: depth, with: volume)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - depth: The starting depth.
    ///   - volume: The volume at depth.
    /// - Returns: The given result, or what `PhysicsCalculator` returns.
    /// - Throws: The given error, or what `PhysicsCalculator` throws.
    /// - Since: 1.0.0
    public func airVolumeToSurface(
        from depth: Depth,
        with volume: Volume) throws(DiveKit.Error) -> Calculation<DecimalResult<Volume>> {
            try recorder.record((depth: depth, volume: volume)) { () throws(DiveKit.Error) in
                try calculator.airVolumeToSurface(from: depth, with: volume)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameter depth: The depth.
    /// - Returns: The given result, or what `PhysicsCalculator` returns.
    /// - Throws: The given error, or what `PhysicsCalculator` throws.
    /// - Since: 1.0.0
    public func atmospheresAbsolute(
        at depth: Depth) throws(DiveKit.Error) -> Calculation<DecimalResult<Pressure>> {
            try recorder.record(depth) { () throws(DiveKit.Error) in
                try calculator.atmospheresAbsolute(at: depth)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - firstDepth: The starting depth.
    ///   - secondDepth: The ending depth.
    /// - Returns: The given result, or what `PhysicsCalculator` returns.
    /// - Throws: The given error, or what `PhysicsCalculator` throws.
    /// - Since: 1.0.0
    public func pressureChange(
        from firstDepth: Depth,
        to secondDepth: Depth) throws(DiveKit.Error) -> Calculation<DecimalResult<Pressure>> {
            try recorder.record((firstDepth: firstDepth, secondDepth: secondDepth)) { () throws(DiveKit.Error) in
                try calculator.pressureChange(from: firstDepth, to: secondDepth)
            }
        }
}
