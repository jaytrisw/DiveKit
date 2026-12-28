import os

/// Allows OSLog's logger to receive DiveKit's log entries.
///
/// - Since: 1.0.0
extension os.Logger: Log.Logger {
    /// Logs an entry to OSLog, with its values visible.
    ///
    /// Anyone who can read the device's log can read the depths, times, and
    /// gases in the entry. To hide them, use a logger that marks the message as
    /// private.
    ///
    /// By default, OSLog does not store ``Log/Level/debug`` entries, which are
    /// the calculations that returned a result. It cuts a line at about 1,024
    /// bytes, so an entry with a long profile or schedule can lose its inputs.
    ///
    /// - Parameter entry: The entry to log.
    /// - Since: 1.0.0
    public func log(_ entry: Log.Entry) {
        log(level: .init(entry.level), "\(entry.callSite.description, privacy: .public) \(entry.message, privacy: .public)")
    }
}

public extension Log.Logger where Self == os.Logger {
    /// DiveKit's own OSLog logger, with the subsystem `DiveKit` and the category
    /// `Calculations`.
    ///
    /// - Since: 1.0.0
    static var diveKit: Self {
        .init(subsystem: "DiveKit", category: "Calculations")
    }
}

private extension OSLogType {
    init(_ level: Log.Level) {
        self = switch level {
            case .debug: .debug
            case .error: .error
        }
    }
}
