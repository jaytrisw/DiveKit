import DiveKit
import DiveKitCore

public extension PhysicsCalculatorMock {
    /// The members of the mock, to give results to or to verify.
    ///
    /// - Since: 1.0.0
    struct Members<Phase>: Sendable {
        let recorder: Mock.Recorder
    }
}

public extension PhysicsCalculatorMock.Members {
    /// Returns the member that matches calls of `gaugePressure(at:)`.
    ///
    /// - Parameter depth: A condition on the depth.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func gaugePressure(
        at depth: Mock.Parameter<Depth>) -> Mock.Member<Phase, Self, Depth, Calculation<DecimalResult<Pressure>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { depth.matches($0) }
        }

    /// Returns the member that matches calls of `airVolumeFromSurface(to:with:)`.
    ///
    /// - Parameters:
    ///   - depth: A condition on the target depth.
    ///   - volume: A condition on the volume at the surface.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func airVolumeFromSurface(
        to depth: Mock.Parameter<Depth>,
        with volume: Mock.Parameter<Volume>) -> Mock.Member<Phase, Self, (depth: Depth, volume: Volume), Calculation<DecimalResult<Volume>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { depth.matches($0.depth) && volume.matches($0.volume) }
        }

    /// Returns the member that matches calls of `airVolumeToSurface(from:with:)`.
    ///
    /// - Parameters:
    ///   - depth: A condition on the starting depth.
    ///   - volume: A condition on the volume at depth.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func airVolumeToSurface(
        from depth: Mock.Parameter<Depth>,
        with volume: Mock.Parameter<Volume>) -> Mock.Member<Phase, Self, (depth: Depth, volume: Volume), Calculation<DecimalResult<Volume>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { depth.matches($0.depth) && volume.matches($0.volume) }
        }

    /// Returns the member that matches calls of `atmospheresAbsolute(at:)`.
    ///
    /// - Parameter depth: A condition on the depth.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func atmospheresAbsolute(
        at depth: Mock.Parameter<Depth>) -> Mock.Member<Phase, Self, Depth, Calculation<DecimalResult<Pressure>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { depth.matches($0) }
        }

    /// Returns the member that matches calls of `pressureChange(from:to:)`.
    ///
    /// - Parameters:
    ///   - firstDepth: A condition on the starting depth.
    ///   - secondDepth: A condition on the ending depth.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func pressureChange(
        from firstDepth: Mock.Parameter<Depth>,
        to secondDepth: Mock.Parameter<Depth>) -> Mock.Member<Phase, Self, (firstDepth: Depth, secondDepth: Depth), Calculation<DecimalResult<Pressure>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { firstDepth.matches($0.firstDepth) && secondDepth.matches($0.secondDepth) }
        }
}
