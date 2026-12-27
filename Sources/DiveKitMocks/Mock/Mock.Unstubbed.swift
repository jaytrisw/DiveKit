public extension Mock {
    /// What a mock does when a call matches none of the results it was given.
    ///
    /// Either way, the call returns what the type being mocked would return, so
    /// a test never stops early.
    ///
    /// - Since: 1.0.0
    enum Unstubbed: Sendable {
        /// The test fails.
        ///
        /// - Since: 1.0.0
        case fails

        /// The call is only recorded.
        ///
        /// - Since: 1.0.0
        case calculates
    }
}
