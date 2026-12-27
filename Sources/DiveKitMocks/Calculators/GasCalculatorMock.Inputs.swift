import DiveKit
import DiveKitCore

public extension GasCalculatorMock {
    /// The arguments of `partialPressure(of:in:at:)`.
    ///
    /// - Since: 1.0.0
    struct PartialPressureInput<Gas: GasRepresentable>: Sendable, Equatable {
        /// The gas.
        ///
        /// - Since: 1.0.0
        public let gas: Gas

        /// The validated blend.
        ///
        /// - Since: 1.0.0
        public let blend: Blend<Blended>

        /// The depth.
        ///
        /// - Since: 1.0.0
        public let depth: Depth
    }

    /// The arguments of `surfaceAirConsumption(at:for:start:end:)`.
    ///
    /// - Since: 1.0.0
    struct SurfaceAirConsumptionStartEndInput: Sendable, Equatable {
        /// The depth.
        ///
        /// - Since: 1.0.0
        public let depth: Depth

        /// The elapsed time.
        ///
        /// - Since: 1.0.0
        public let minutes: Minutes

        /// The starting tank pressure.
        ///
        /// - Since: 1.0.0
        public let startGas: Pressure

        /// The ending tank pressure.
        ///
        /// - Since: 1.0.0
        public let endGas: Pressure
    }

    /// The arguments of `surfaceAirConsumption(at:for:consuming:)`.
    ///
    /// - Since: 1.0.0
    struct SurfaceAirConsumptionConsumingInput: Sendable, Equatable {
        /// The depth.
        ///
        /// - Since: 1.0.0
        public let depth: Depth

        /// The elapsed time.
        ///
        /// - Since: 1.0.0
        public let minutes: Minutes

        /// The consumed tank pressure.
        ///
        /// - Since: 1.0.0
        public let gasConsumed: Pressure
    }

    /// The arguments of `respiratoryMinuteVolume(at:for:consuming:with:)`.
    ///
    /// - Since: 1.0.0
    struct RespiratoryMinuteVolumeInput: Sendable, Equatable {
        /// The depth.
        ///
        /// - Since: 1.0.0
        public let depth: Depth

        /// The elapsed time.
        ///
        /// - Since: 1.0.0
        public let minutes: Minutes

        /// The consumed tank pressure.
        ///
        /// - Since: 1.0.0
        public let gasConsumed: Pressure

        /// The tank used for the dive.
        ///
        /// - Since: 1.0.0
        public let tank: Tank
    }
}
