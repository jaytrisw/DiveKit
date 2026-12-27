@_spi(Experimental) import DiveKit
import DiveKitCore

/// A mock of a decompression calculator that records its calls.
///
/// ```swift
/// let mock = DecompressionCalculatorMock(.metric, water: .salt)
///
/// given(mock)
///     .noDecompressionLimit(of: .any, at: .value(30), breathing: .any)
///     .willReturn(.mock(.minutes(20), configuration: mock.configuration))
/// ```
///
/// A call that matches none of the given results fails the test, and returns
/// what `BuhlmannCalculator` calculates. Use ``Mock/Unstubbed/calculates`` to
/// allow such calls.
///
/// It uses the tissues of `BuhlmannCalculator`, which only that calculator can
/// create. To give ``surfaceTissues()`` or ``loaded(_:through:)`` a result, get
/// the tissues from a real calculator.
///
/// - Since: 1.0.0
@_spi(Experimental)
public final class DecompressionCalculatorMock: ConfigurationProviding, Mocking {
    /// The configuration passed to the mock.
    ///
    /// - Since: 1.0.0
    public let configuration: Configuration

    private let calculator: BuhlmannCalculator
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

@_spi(Experimental)
public extension DecompressionCalculatorMock {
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

@_spi(Experimental)
extension DecompressionCalculatorMock: DecompressionCalculating {
    /// The tissues of the calculator being mocked.
    ///
    /// - Since: 1.0.0
    public typealias Tissues = BuhlmannCalculator.Tissues

    /// Records a call and returns the result given for it.
    ///
    /// - Returns: The given result, or what `BuhlmannCalculator` returns.
    /// - Throws: The given error, or what `BuhlmannCalculator` throws.
    /// - Since: 1.0.0
    public func surfaceTissues() throws(DiveKit.Error) -> Tissues {
        try recorder.record(()) { () throws(DiveKit.Error) in
            try calculator.surfaceTissues()
        }
    }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - tissues: The tissues at the start of the profile.
    ///   - profile: The segments, in order.
    /// - Returns: The given result, or what `BuhlmannCalculator` returns.
    /// - Throws: The given error, or what `BuhlmannCalculator` throws.
    /// - Since: 1.0.0
    public func loaded(
        _ tissues: Tissues,
        through profile: [DiveSegment]) throws(DiveKit.Error) -> Tissues {
            try recorder.record((tissues: tissues, profile: profile)) { () throws(DiveKit.Error) in
                try calculator.loaded(tissues, through: profile)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameter tissues: The tissues.
    /// - Returns: The given result, or what `BuhlmannCalculator` returns.
    /// - Throws: The given error, or what `BuhlmannCalculator` throws.
    /// - Since: 1.0.0
    public func ceiling(
        of tissues: Tissues) throws(DiveKit.Error) -> Calculation<DecimalResult<Depth>> {
            try recorder.record(tissues) { () throws(DiveKit.Error) in
                try calculator.ceiling(of: tissues)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - tissues: The tissues.
    ///   - depth: The depth.
    ///   - blend: The breathing gas.
    /// - Returns: The given result, or what `BuhlmannCalculator` returns.
    /// - Throws: The given error, or what `BuhlmannCalculator` throws.
    /// - Since: 1.0.0
    public func noDecompressionLimit(
        of tissues: Tissues,
        at depth: Depth,
        breathing blend: Blend<Blended>) throws(DiveKit.Error) -> Calculation<NoDecompressionLimit> {
            try recorder.record(NoDecompressionLimitInput(tissues: tissues, depth: depth, blend: blend)) { () throws(DiveKit.Error) in
                try calculator.noDecompressionLimit(of: tissues, at: depth, breathing: blend)
            }
        }

    /// Records a call and returns the result given for it.
    ///
    /// - Parameters:
    ///   - tissues: The tissues.
    ///   - depth: The depth at the start of the ascent.
    ///   - blend: The gas breathed at the start of the ascent.
    ///   - gases: Gases to switch to during the ascent.
    /// - Returns: The given result, or what `BuhlmannCalculator` returns.
    /// - Throws: The given error, or what `BuhlmannCalculator` throws.
    /// - Since: 1.0.0
    public func schedule(
        of tissues: Tissues,
        from depth: Depth,
        breathing blend: Blend<Blended>,
        switchingTo gases: [Blend<Blended>]) throws(DiveKit.Error) -> Calculation<DecompressionSchedule> {
            try recorder.record(ScheduleInput(tissues: tissues, depth: depth, blend: blend, gases: gases)) { () throws(DiveKit.Error) in
                try calculator.schedule(of: tissues, from: depth, breathing: blend, switchingTo: gases)
            }
        }
}
