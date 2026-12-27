@_spi(Experimental) import DiveKit
import DiveKitCore

@_spi(Experimental)
public extension OxygenExposure.Model {
    /// A mock of an oxygen exposure model that records its calls.
    ///
    /// Pass ``model`` wherever DiveKit takes an `OxygenExposure.Model`.
    ///
    /// ```swift
    /// let mock = OxygenExposure.Model.Mock()
    ///
    /// given(mock)
    ///     .toxicityUnits(duration: .value(20)).willReturn(7)
    ///     .centralNervousSystem().willReturn(nil)
    ///
    /// let exposure = try calculator.oxygenExposure(through: profile, using: mock.model)
    /// ```
    ///
    /// A call that matches none of the given results fails the test, and returns
    /// what the original model calculates. Use ``Mock/Unstubbed/calculates`` to
    /// allow such calls.
    ///
    /// - Since: 1.0.0
    final class Mock: Mocking {
        /// The model to pass to DiveKit.
        ///
        /// - Since: 1.0.0
        public let model: OxygenExposure.Model

        private let recorder: DiveKitMocks.Mock.Recorder

        /// Creates a mock.
        ///
        /// - Parameters:
        ///   - original: The model that calculates calls with no given result.
        ///   - unstubbed: What the mock does when a call has no given result.
        /// - Since: 1.0.0
        public init(_ original: OxygenExposure.Model = .baker, unstubbed: DiveKitMocks.Mock.Unstubbed = .fails) {
            let recorder = DiveKitMocks.Mock.Recorder(unstubbed: unstubbed)
            self.recorder = recorder
            model = .init(
                toxicityUnits: { accumulated, oxygen, duration in
                    recorder.record(
                        Input(accumulated: accumulated, oxygen: oxygen, duration: duration),
                        function: "toxicityUnits(accumulated:oxygen:duration:)") {
                            original.toxicityUnits(accumulated, oxygen, duration)
                        }
                },
                centralNervousSystem: { accumulated, oxygen, duration in
                    recorder.record(
                        Input(accumulated: accumulated, oxygen: oxygen, duration: duration),
                        function: "centralNervousSystem(accumulated:oxygen:duration:)") {
                            original.centralNervousSystem(accumulated, oxygen, duration)
                        }
                })
        }
    }
}

@_spi(Experimental)
public extension OxygenExposure.Model.Mock {
    /// The arguments of `toxicityUnits` and `centralNervousSystem`.
    ///
    /// - Since: 1.0.0
    struct Input: Sendable {
        /// The total before the segment.
        ///
        /// - Since: 1.0.0
        public let accumulated: Double

        /// The oxygen partial pressures at the start and end of the segment, in
        /// atmospheres.
        ///
        /// - Since: 1.0.0
        public let oxygen: (from: Double, to: Double)

        /// The segment duration, in minutes.
        ///
        /// - Since: 1.0.0
        public let duration: Double
    }

    /// The members of the mock, to give results to or to verify.
    ///
    /// - Since: 1.0.0
    struct Members<Phase>: Sendable {
        let recorder: DiveKitMocks.Mock.Recorder
    }

    /// The members that can be given a result. Prefer ``given(_:)``.
    ///
    /// - Since: 1.0.0
    var stubs: Members<DiveKitMocks.Mock.Stubbing> {
        .init(recorder: recorder)
    }

    /// The members whose calls can be verified. Prefer ``verify(_:)``.
    ///
    /// - Since: 1.0.0
    var verification: Members<DiveKitMocks.Mock.Verifying> {
        .init(recorder: recorder)
    }
}

@_spi(Experimental)
public extension OxygenExposure.Model.Mock.Members {
    /// Returns the member that matches calls of `toxicityUnits`.
    ///
    /// - Parameters:
    ///   - accumulated: A condition on the total before the segment, in oxygen
    ///     toxicity units.
    ///   - oxygen: A condition on the oxygen partial pressures at the start and
    ///     end of the segment, in atmospheres.
    ///   - duration: A condition on the segment duration, in minutes.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func toxicityUnits(
        accumulated: DiveKitMocks.Mock.Parameter<Double> = .any,
        oxygen: DiveKitMocks.Mock.Parameter<(from: Double, to: Double)> = .any,
        duration: DiveKitMocks.Mock.Parameter<Double> = .any) -> DiveKitMocks.Mock.Member<Phase, Self, OxygenExposure.Model.Mock.Input, Double, Never> {
            .init(members: self, recorder: recorder, function: #function) {
                accumulated.matches($0.accumulated) && oxygen.matches($0.oxygen) && duration.matches($0.duration)
            }
        }

    /// Returns the member that matches calls of `centralNervousSystem`.
    ///
    /// - Parameters:
    ///   - accumulated: A condition on the fraction before the segment, where
    ///     `1` is 100%.
    ///   - oxygen: A condition on the oxygen partial pressures at the start and
    ///     end of the segment, in atmospheres.
    ///   - duration: A condition on the segment duration, in minutes.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func centralNervousSystem(
        accumulated: DiveKitMocks.Mock.Parameter<Double> = .any,
        oxygen: DiveKitMocks.Mock.Parameter<(from: Double, to: Double)> = .any,
        duration: DiveKitMocks.Mock.Parameter<Double> = .any) -> DiveKitMocks.Mock.Member<Phase, Self, OxygenExposure.Model.Mock.Input, Double?, Never> {
            .init(members: self, recorder: recorder, function: #function) {
                accumulated.matches($0.accumulated) && oxygen.matches($0.oxygen) && duration.matches($0.duration)
            }
        }
}
