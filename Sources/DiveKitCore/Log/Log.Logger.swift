public extension Log {
    /// A type that receives DiveKit's log entries.
    ///
    /// `Logger` from the `os` module conforms, and is the only logger DiveKit
    /// provides. Conform another type to send entries somewhere else.
    ///
    /// ```swift
    /// struct ConsoleLogger: Log.Logger {
    ///     func log(_ entry: Log.Entry) {
    ///         print(entry.level, entry.callSite, entry.message)
    ///     }
    /// }
    /// ```
    ///
    /// - Since: 1.0.0
    protocol Logger: Sendable {
        /// Logs an entry.
        ///
        /// DiveKit calls this synchronously, on the thread of the calculation,
        /// so a slow logger slows the calculation. Calculations can run on
        /// several threads at once.
        ///
        /// - Important: A calculation made here is logged too, which calls this
        ///   method again. Make it inside `withMode(_:operation:)` with
        ///   ``Log/Mode/disabled``.
        ///
        /// - Parameter entry: The entry to log.
        /// - Since: 1.0.0
        func log(_ entry: Log.Entry)
    }
}
