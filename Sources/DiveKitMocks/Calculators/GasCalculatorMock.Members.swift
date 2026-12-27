import DiveKit
import DiveKitCore

public extension GasCalculatorMock {
    /// The members of the mock, to give results to or to verify.
    ///
    /// - Since: 1.0.0
    struct Members<Phase>: Sendable {
        let recorder: Mock.Recorder
    }
}

public extension GasCalculatorMock.Members {
    /// Returns the member that matches calls of `partialPressure(of:at:)`.
    ///
    /// - Parameters:
    ///   - fractionalPressure: A condition on the gas fraction.
    ///   - depth: A condition on the depth.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func partialPressure<Gas: GasRepresentable>(
        of fractionalPressure: Mock.Parameter<FractionalPressure<Gas>>,
        at depth: Mock.Parameter<Depth>) -> Mock.Member<Phase, Self, (fractionalPressure: FractionalPressure<Gas>, depth: Depth), Calculation<PartialPressure<Gas>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { fractionalPressure.matches($0.fractionalPressure) && depth.matches($0.depth) }
        }

    /// Returns the member that matches calls of `bestBlend(for:partialPressure:)`.
    ///
    /// - Parameters:
    ///   - depth: A condition on the target depth.
    ///   - partialPressure: A condition on the target oxygen partial pressure.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func bestBlend(
        for depth: Mock.Parameter<Depth>,
        partialPressure: Mock.Parameter<PartialPressure<Oxygen>>) -> Mock.Member<Phase, Self, (depth: Depth, partialPressure: PartialPressure<Oxygen>), Calculation<Blend<Blended>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { depth.matches($0.depth) && partialPressure.matches($0.partialPressure) }
        }

    /// Returns the member that matches calls of `equivalentAirDepth(for:with:)`.
    ///
    /// - Parameters:
    ///   - depth: A condition on the actual depth.
    ///   - blend: A condition on the validated blend.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func equivalentAirDepth(
        for depth: Mock.Parameter<Depth>,
        with blend: Mock.Parameter<Blend<Blended>>) -> Mock.Member<Phase, Self, (depth: Depth, blend: Blend<Blended>), Calculation<DecimalResult<Depth>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { depth.matches($0.depth) && blend.matches($0.blend) }
        }

    /// Returns the member that matches calls of `maximumOperatingDepth(for:in:)`.
    ///
    /// - Parameters:
    ///   - partialPressure: A condition on the maximum allowed oxygen partial pressure.
    ///   - blend: A condition on the validated blend.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func maximumOperatingDepth(
        for partialPressure: Mock.Parameter<PartialPressure<Oxygen>>,
        in blend: Mock.Parameter<Blend<Blended>>) -> Mock.Member<Phase, Self, (partialPressure: PartialPressure<Oxygen>, blend: Blend<Blended>), Calculation<DecimalResult<Depth>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { partialPressure.matches($0.partialPressure) && blend.matches($0.blend) }
        }

    /// Returns the member that matches calls of `partialPressure(of:in:at:)`.
    ///
    /// - Parameters:
    ///   - gas: A condition on the gas.
    ///   - blend: A condition on the validated blend.
    ///   - depth: A condition on the depth.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func partialPressure<Gas: GasRepresentable>(
        of gas: Mock.Parameter<Gas>,
        in blend: Mock.Parameter<Blend<Blended>>,
        at depth: Mock.Parameter<Depth>) -> Mock.Member<Phase, Self, GasCalculatorMock.PartialPressureInput<Gas>, Calculation<PartialPressure<Gas>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { gas.matches($0.gas) && blend.matches($0.blend) && depth.matches($0.depth) }
        }

    /// Returns the member that matches calls of `surfaceAirConsumption(at:for:start:end:)`.
    ///
    /// - Parameters:
    ///   - depth: A condition on the depth.
    ///   - minutes: A condition on the elapsed time.
    ///   - startGas: A condition on the starting tank pressure.
    ///   - endGas: A condition on the ending tank pressure.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func surfaceAirConsumption(
        at depth: Mock.Parameter<Depth>,
        for minutes: Mock.Parameter<Minutes>,
        start startGas: Mock.Parameter<Pressure>,
        end endGas: Mock.Parameter<Pressure>) -> Mock.Member<Phase, Self, GasCalculatorMock.SurfaceAirConsumptionStartEndInput, Calculation<DecimalResult<Rate<Pressure>>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { depth.matches($0.depth) && minutes.matches($0.minutes) && startGas.matches($0.startGas) && endGas.matches($0.endGas) }
        }

    /// Returns the member that matches calls of `surfaceAirConsumption(at:for:consuming:)`.
    ///
    /// - Parameters:
    ///   - depth: A condition on the depth.
    ///   - minutes: A condition on the elapsed time.
    ///   - gasConsumed: A condition on the consumed tank pressure.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func surfaceAirConsumption(
        at depth: Mock.Parameter<Depth>,
        for minutes: Mock.Parameter<Minutes>,
        consuming gasConsumed: Mock.Parameter<Pressure>) -> Mock.Member<Phase, Self, GasCalculatorMock.SurfaceAirConsumptionConsumingInput, Calculation<DecimalResult<Rate<Pressure>>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { depth.matches($0.depth) && minutes.matches($0.minutes) && gasConsumed.matches($0.gasConsumed) }
        }

    /// Returns the member that matches calls of `respiratoryMinuteVolume(at:for:consuming:with:)`.
    ///
    /// - Parameters:
    ///   - depth: A condition on the depth.
    ///   - minutes: A condition on the elapsed time.
    ///   - gasConsumed: A condition on the consumed tank pressure.
    ///   - tank: A condition on the tank used for the dive.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func respiratoryMinuteVolume(
        at depth: Mock.Parameter<Depth>,
        for minutes: Mock.Parameter<Minutes>,
        consuming gasConsumed: Mock.Parameter<Pressure>,
        with tank: Mock.Parameter<Tank>) -> Mock.Member<Phase, Self, GasCalculatorMock.RespiratoryMinuteVolumeInput, Calculation<DecimalResult<Rate<Volume>>>, DiveKit.Error> {
            .init(members: self, recorder: recorder, function: #function) { depth.matches($0.depth) && minutes.matches($0.minutes) && gasConsumed.matches($0.gasConsumed) && tank.matches($0.tank) }
        }
}
