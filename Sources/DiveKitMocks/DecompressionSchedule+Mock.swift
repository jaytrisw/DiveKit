@_spi(Experimental) import DiveKit
import DiveKitCore

@_spi(Experimental)
public extension DecompressionSchedule {
    /// Creates a schedule for a mock to return.
    ///
    /// - Parameter segments: The segments of the ascent, in order. They are not
    ///   checked, so they can leave gaps or end below the surface.
    /// - Returns: The schedule.
    /// - Since: 1.0.0
    static func mock(_ segments: [DiveSegment]) -> Self {
        .init(segments: segments)
    }
}
