import DiveKit
import DiveKitCore

public extension BuoyancyCalculatorMock {
    /// The members of the mock, to give results to or to verify.
    ///
    /// - Since: 1.0.0
    struct Members<Phase>: Sendable {
        let recorder: Mock.Recorder
    }
}

public extension BuoyancyCalculatorMock.Members {
    /// Returns the member that matches calls of `buoyancy(of:)`.
    ///
    /// - Parameter object: A condition on the object.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func buoyancy(
        of object: Mock.Parameter<Object>) -> Mock.Member<Phase, Self, Object, Calculation<Buoyancy>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { object.matches($0) }
        }

    /// Returns the member that matches calls of `buoyancyOfObject(weighing:andDisplacing:)`.
    ///
    /// - Parameters:
    ///   - weight: A condition on the object's weight.
    ///   - volume: A condition on the object's displaced volume.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func buoyancyOfObject(
        weighing weight: Mock.Parameter<Mass>,
        andDisplacing volume: Mock.Parameter<Volume>) -> Mock.Member<Phase, Self, (weight: Mass, volume: Volume), Calculation<Buoyancy>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { weight.matches($0.weight) && volume.matches($0.volume) }
        }

    /// Returns the member that matches calls of `volumeOfObject(weighing:with:)`.
    ///
    /// - Parameters:
    ///   - weight: A condition on the object's weight.
    ///   - buoyancy: A condition on the object's buoyancy.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func volumeOfObject(
        weighing weight: Mock.Parameter<Mass>,
        with buoyancy: Mock.Parameter<Buoyancy>) -> Mock.Member<Phase, Self, (weight: Mass, buoyancy: Buoyancy), Calculation<DecimalResult<Volume>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { weight.matches($0.weight) && buoyancy.matches($0.buoyancy) }
        }
}
