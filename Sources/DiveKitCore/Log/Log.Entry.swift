public extension Log {
    /// One logged calculation.
    ///
    /// - Since: 1.0.0
    struct Entry: Sendable, Equatable {
        /// The importance of the entry.
        ///
        /// - Since: 1.0.0
        public let level: Level

        /// The calculator method that was called, as errors report it.
        ///
        /// - Since: 1.0.0
        public let callSite: CallSite

        /// The configuration, the result or error, and the inputs, in that order.
        ///
        /// The inputs are in the order of the method's parameters. The message is
        /// in English, whatever the locale.
        ///
        /// - Important: The text is for people to read and can change in any
        ///   release. Do not parse it.
        ///
        /// - Since: 1.0.0
        public let message: String

        /// Creates an entry.
        ///
        /// - Parameters:
        ///   - level: The importance of the entry.
        ///   - callSite: The calculator method that was called.
        ///   - message: The configuration, the result or error, and the inputs.
        /// - Since: 1.0.0
        package init(level: Level, callSite: CallSite, message: String) {
            self.level = level
            self.callSite = callSite
            self.message = message
        }
    }
}
