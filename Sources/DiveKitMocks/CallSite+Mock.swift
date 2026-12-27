import DiveKit
import DiveKitCore

public extension CallSite {
    /// Creates a call site for an error that a mock throws.
    ///
    /// ```swift
    /// let error = DiveKit.Error.negative(.depth(-1), .mock())
    /// ```
    ///
    /// - Parameter description: The call site's description.
    /// - Returns: The call site.
    /// - Since: 1.0.0
    static func mock(_ description: String = "mock") -> Self {
        .init(description: description)
    }
}
