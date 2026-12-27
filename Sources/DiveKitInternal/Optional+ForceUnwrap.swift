extension Optional {
    /// Returns the wrapped value, or stops execution with a message when `nil`.
    ///
    /// This is an internal escape hatch for invariants that cannot be expressed
    /// as typed Swift errors. It behaves like force-unwrapping, but reports a
    /// custom message at the caller's location, including in release builds.
    ///
    /// - Parameters:
    ///   - message: A message describing the failure, evaluated only if the value
    ///     is `nil`.
    ///   - file: The file reported with the message. Defaults to the caller's.
    ///   - line: The line reported with the message. Defaults to the caller's.
    ///
    /// - Returns: The wrapped value if `self` is `.some`.
    ///
    /// ```swift
    /// let value: Int? = 42
    /// let unwrapped = value.forceUnwrap("Expected value to be present")
    /// ```
    ///
    /// - Warning: Callers cannot recover from a `nil` value, so use this only for
    ///   programmer errors or unrecoverable internal invariants.
    /// - Since: 1.0.0
    package func forceUnwrap(
        _ message: @autoclosure () -> String = "",
        file: StaticString = #file,
        line: UInt = #line) -> Wrapped {
            guard let wrapped = self else {
                fatalError(message(), file: file, line: line)
            }
            return wrapped
        }
}
