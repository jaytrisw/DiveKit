public extension Log {
    /// Whether DiveKit logs its calculations, and where to.
    ///
    /// - Since: 1.0.0
    enum Mode: Sendable {
        /// Nothing is logged.
        ///
        /// - Since: 1.0.0
        case disabled

        /// Every entry goes to each of the loggers, in order.
        ///
        /// Use this case for a list built at run time. An empty list logs
        /// nothing, as with ``disabled``.
        ///
        /// - Since: 1.0.0
        case enabled([any Log.Logger])
    }
}

public extension Log.Mode {
    /// Logs to DiveKit's own OSLog logger, ``Log/Logger/diveKit``.
    ///
    /// - Since: 1.0.0
    static var enabled: Self {
        .enabled(.diveKit)
    }

    /// Returns a mode that logs to one or more loggers.
    ///
    /// ```swift
    /// let logger = Logger(subsystem: "com.example.app", category: "DiveKit")
    /// Log.standard.set(.enabled(logger, .diveKit))
    /// ```
    ///
    /// - Parameters:
    ///   - logger: The first logger to receive each entry.
    ///   - others: More loggers, which receive each entry in order.
    /// - Returns: The enabled mode.
    /// - Since: 1.0.0
    static func enabled(_ logger: any Log.Logger, _ others: any Log.Logger...) -> Self {
        .enabled([logger] + others)
    }
}
