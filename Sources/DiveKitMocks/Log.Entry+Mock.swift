import DiveKit
import DiveKitCore

public extension Log.Entry {
    /// Creates an entry for a test of a logger.
    ///
    /// ```swift
    /// logger.log(.mock(level: .error, message: "threw negative depth -1.0"))
    /// ```
    ///
    /// - Parameters:
    ///   - level: The importance of the entry.
    ///   - callSite: The calculator method that was called.
    ///   - message: The text of the entry.
    /// - Returns: The entry.
    /// - Since: 1.0.0
    static func mock(
        level: Log.Level = .debug,
        callSite: CallSite = .mock(),
        message: String = "mock") -> Self {
            .init(level: level, callSite: callSite, message: message)
        }
}
