public extension Log {
    /// The importance of a log entry.
    ///
    /// Later releases can add levels, so a `switch` over a level needs an
    /// `@unknown default` case.
    ///
    /// - Since: 1.0.0
    #if hasAttribute(nonexhaustive) // Swift 6.2.3
    @nonexhaustive
    #endif
    enum Level: Sendable {
        /// A calculation returned a result.
        ///
        /// - Since: 1.0.0
        case debug

        /// A calculation threw an error.
        ///
        /// - Since: 1.0.0
        case error
    }
}
