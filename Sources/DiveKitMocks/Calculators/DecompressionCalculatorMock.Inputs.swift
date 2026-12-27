@_spi(Experimental) import DiveKit
import DiveKitCore

@_spi(Experimental)
public extension DecompressionCalculatorMock {
    /// The arguments of `noDecompressionLimit(of:at:breathing:)`.
    ///
    /// - Since: 1.0.0
    struct NoDecompressionLimitInput: Sendable, Equatable {
        /// The tissues.
        ///
        /// - Since: 1.0.0
        public let tissues: Tissues

        /// The depth.
        ///
        /// - Since: 1.0.0
        public let depth: Depth

        /// The breathing gas.
        ///
        /// - Since: 1.0.0
        public let blend: Blend<Blended>
    }

    /// The arguments of `schedule(of:from:breathing:switchingTo:)`.
    ///
    /// - Since: 1.0.0
    struct ScheduleInput: Sendable, Equatable {
        /// The tissues.
        ///
        /// - Since: 1.0.0
        public let tissues: Tissues

        /// The depth at the start of the ascent.
        ///
        /// - Since: 1.0.0
        public let depth: Depth

        /// The gas breathed at the start of the ascent.
        ///
        /// - Since: 1.0.0
        public let blend: Blend<Blended>

        /// Gases to switch to during the ascent.
        ///
        /// - Since: 1.0.0
        public let gases: [Blend<Blended>]
    }
}
