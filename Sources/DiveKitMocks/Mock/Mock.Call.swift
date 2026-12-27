public extension Mock {
    /// A recorded call, with what went in and what came out.
    ///
    /// ```swift
    /// let calls = verify(mock).maximumOperatingDepth(for: .any, in: .any).calls
    /// let call = try #require(calls.first)
    ///
    /// #expect(call.input.partialPressure == 1.4)
    /// #expect(try call.output.get().result.value == 33.75)
    /// ```
    ///
    /// - Since: 1.0.0
    struct Call<Input: Sendable, Output: Sendable, Failure: Swift.Error>: Sendable {
        /// The arguments of the call. A single argument is the input itself, and
        /// several are read by name, such as `call.input.depth`.
        ///
        /// - Since: 1.0.0
        public let input: Input

        /// The value the mock returned, or the error it threw.
        ///
        /// - Since: 1.0.0
        public let output: Result<Output, Failure>
    }
}
