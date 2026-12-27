@_spi(Experimental) import DiveKit
import DiveKitCore

@_spi(Experimental)
public extension DecompressionCalculatorMock {
    /// The members of the mock, to give results to or to verify.
    ///
    /// - Since: 1.0.0
    struct Members<Phase>: Sendable {
        let recorder: Mock.Recorder
    }
}

@_spi(Experimental)
public extension DecompressionCalculatorMock.Members {
    /// The tissues of the calculator being mocked.
    ///
    /// - Since: 1.0.0
    typealias Tissues = BuhlmannCalculator.Tissues

    /// Returns the member that matches calls of `surfaceTissues()`.
    ///
    /// - Returns: The member.
    /// - Since: 1.0.0
    func surfaceTissues() -> Mock.Member<Phase, Self, Void, Tissues, DiveKit.Error> {
        .init(members: self, recorder: recorder, function: #function) { true }
    }

    /// Returns the member that matches calls of `loaded(_:through:)`.
    ///
    /// - Parameters:
    ///   - tissues: A condition on the tissues at the start of the profile.
    ///   - profile: A condition on the segments, in order.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func loaded(
        _ tissues: Mock.Parameter<Tissues>,
        through profile: Mock.Parameter<[DiveSegment]>) -> Mock.Member<Phase, Self, (tissues: Tissues, profile: [DiveSegment]), Tissues, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { tissues.matches($0.tissues) && profile.matches($0.profile) }
        }

    /// Returns the member that matches calls of `ceiling(of:)`.
    ///
    /// - Parameter tissues: A condition on the tissues.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func ceiling(
        of tissues: Mock.Parameter<Tissues>) -> Mock.Member<Phase, Self, Tissues, Calculation<DecimalResult<Depth>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { tissues.matches($0) }
        }

    /// Returns the member that matches calls of `noDecompressionLimit(of:at:breathing:)`.
    ///
    /// - Parameters:
    ///   - tissues: A condition on the tissues.
    ///   - depth: A condition on the depth.
    ///   - blend: A condition on the breathing gas.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func noDecompressionLimit(
        of tissues: Mock.Parameter<Tissues>,
        at depth: Mock.Parameter<Depth>,
        breathing blend: Mock.Parameter<Blend<Blended>>) -> Mock.Member<Phase, Self, DecompressionCalculatorMock.NoDecompressionLimitInput, Calculation<NoDecompressionLimit>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { tissues.matches($0.tissues) && depth.matches($0.depth) && blend.matches($0.blend) }
        }

    /// Returns the member that matches calls of `schedule(of:from:breathing:switchingTo:)`.
    ///
    /// - Parameters:
    ///   - tissues: A condition on the tissues.
    ///   - depth: A condition on the depth at the start of the ascent.
    ///   - blend: A condition on the gas breathed at the start of the ascent.
    ///   - gases: A condition on gases to switch to during the ascent.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func schedule(
        of tissues: Mock.Parameter<Tissues>,
        from depth: Mock.Parameter<Depth>,
        breathing blend: Mock.Parameter<Blend<Blended>>,
        switchingTo gases: Mock.Parameter<[Blend<Blended>]>) -> Mock.Member<Phase, Self, DecompressionCalculatorMock.ScheduleInput, Calculation<DecompressionSchedule>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { tissues.matches($0.tissues) && depth.matches($0.depth) && blend.matches($0.blend) && gases.matches($0.gases) }
        }
}
