@_spi(Experimental) import DiveKit

@_spi(Experimental)
public extension Tissue.Loading {
    /// A mock of a tissue loading equation that records its calls.
    ///
    /// Pass ``loading`` wherever DiveKit takes a `Tissue.Loading`.
    ///
    /// ```swift
    /// let mock = Tissue.Loading.Mock()
    ///
    /// given(mock).load().willReturn(1)
    ///
    /// let loaded = try compartment.loaded(for: 10, inspired: nitrogen, using: mock.loading)
    ///
    /// verify(mock).load(duration: .value(10)).called(.once)
    /// ```
    ///
    /// A call that matches none of the given results fails the test, and
    /// returns what the original equation calculates. Use
    /// ``Mock/Unstubbed/calculates`` to allow such calls.
    ///
    /// - Since: 1.0.0
    final class Mock: Mocking {
        /// The equation to pass to DiveKit.
        ///
        /// - Since: 1.0.0
        public let loading: Tissue.Loading

        private let recorder: DiveKitMocks.Mock.Recorder

        /// Creates a mock.
        ///
        /// - Parameters:
        ///   - original: The equation that calculates calls with no given result.
        ///   - unstubbed: What the mock does when a call has no given result.
        /// - Since: 1.0.0
        public init(_ original: Tissue.Loading = .schreiner, unstubbed: DiveKitMocks.Mock.Unstubbed = .fails) {
            let recorder = DiveKitMocks.Mock.Recorder(unstubbed: unstubbed)
            self.recorder = recorder
            loading = .init { tension, inspired, halfTime, duration in
                recorder.record(
                    Input(tension: tension, inspired: inspired, halfTime: halfTime, duration: duration),
                    function: "load(tension:inspired:halfTime:duration:)") {
                        original.load(tension, inspired, halfTime, duration)
                    }
            }
        }
    }
}

@_spi(Experimental)
public extension Tissue.Loading.Mock {
    /// The arguments of `load`.
    ///
    /// - Since: 1.0.0
    struct Input: Sendable {
        /// The tension at the start of the segment, in atmospheres.
        ///
        /// - Since: 1.0.0
        public let tension: Double

        /// The inspired partial pressures at the start and end of the segment, in
        /// atmospheres.
        ///
        /// - Since: 1.0.0
        public let inspired: (from: Double, to: Double)

        /// The gas half-time, in minutes.
        ///
        /// - Since: 1.0.0
        public let halfTime: Double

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
public extension Tissue.Loading.Mock.Members {
    /// Returns the member that matches calls of `load`.
    ///
    /// - Parameters:
    ///   - tension: A condition on the tension at the start of the segment, in
    ///     atmospheres.
    ///   - inspired: A condition on the inspired partial pressures at the start
    ///     and end of the segment, in atmospheres.
    ///   - halfTime: A condition on the gas half-time, in minutes.
    ///   - duration: A condition on the segment duration, in minutes.
    /// - Returns: The member.
    /// - Since: 1.0.0
    func load(
        tension: DiveKitMocks.Mock.Parameter<Double> = .any,
        inspired: DiveKitMocks.Mock.Parameter<(from: Double, to: Double)> = .any,
        halfTime: DiveKitMocks.Mock.Parameter<Double> = .any,
        duration: DiveKitMocks.Mock.Parameter<Double> = .any) -> DiveKitMocks.Mock.Member<Phase, Self, Tissue.Loading.Mock.Input, Double, Never> {
            .init(members: self, recorder: recorder, function: #function) {
                tension.matches($0.tension)
                    && inspired.matches($0.inspired)
                    && halfTime.matches($0.halfTime)
                    && duration.matches($0.duration)
            }
        }
}
