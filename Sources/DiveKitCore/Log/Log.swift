import os

/// Stores the logging configuration used by DiveKit.
///
/// Logging is disabled until ``standard`` is given another ``Mode``. While it is
/// enabled, each calculator method logs one ``Entry`` with its configuration,
/// its inputs, and its result or error. Logging never changes a result.
///
/// Set the shared default once, at launch, or use `withMode(_:operation:)` to
/// log a single operation.
///
/// ```swift
/// Log.standard.set(.enabled)
/// ```
///
/// - Since: 1.0.0
public final class Log: Sendable {
    /// The shared logging configuration.
    ///
    /// - Since: 1.0.0
    public static let standard: Log = .init()

    @TaskLocal private static var scopedMode: Mode?

    private let sharedMode: OSAllocatedUnfairLock<Mode> = .init(initialState: .disabled)

    /// Creates a configuration with its own shared default, which is disabled.
    ///
    /// Tests use this to call ``set(_:)`` without changing ``standard``. Scopes
    /// opened with `withMode(_:operation:)` apply to every configuration.
    ///
    /// - Since: 1.0.0
    package init() {}

    /// The mode currently active for DiveKit logging.
    ///
    /// When called inside `withMode(_:operation:)`, this returns the scoped mode
    /// for the current task hierarchy. Outside a scoped override, it returns the
    /// shared default mode.
    ///
    /// Use ``set(_:)`` to replace the shared default mode.
    ///
    /// - Since: 1.0.0
    public var mode: Mode {
        Self.scopedMode ?? sharedMode.withLock { $0 }
    }

    /// Replaces the shared default mode used for DiveKit logging.
    ///
    /// This changes future calculations that do not have a scoped mode override.
    /// Scoped overrides installed with `withMode(_:operation:)` continue to take
    /// precedence within their task hierarchy.
    ///
    /// ```swift
    /// let logger = Logger(subsystem: "com.example.app", category: "DiveKit")
    /// Log.standard.set(.enabled(logger))
    /// ```
    ///
    /// - Parameter mode: The mode to use as the shared default.
    /// - Since: 1.0.0
    public func set(_ mode: Mode) {
        sharedMode.withLock { $0 = mode }
    }

    /// Performs an operation with a temporary logging mode.
    ///
    /// The mode is scoped to the current task hierarchy and does not replace the
    /// shared default mode. It replaces the mode of an outer scope, and does not
    /// add loggers to it.
    ///
    /// The scope does not reach work started with `Task.detached` or on a
    /// dispatch queue, which uses the shared default mode.
    ///
    /// ```swift
    /// let depth = try Log.standard.withMode(.enabled) {
    ///     try calculator.maximumOperatingDepth(for: 1.4, in: blend)
    /// }
    /// ```
    ///
    /// - Parameters:
    ///   - mode: The mode to use while `operation` runs.
    ///   - operation: The operation to perform.
    /// - Returns: The value returned by `operation`.
    /// - Throws: The error thrown by `operation`, with its type.
    /// - Since: 1.0.0
    public func withMode<Result, Failure: Swift.Error>(
        _ mode: Mode,
        operation: () throws(Failure) -> Result) throws(Failure) -> Result {
            // `withValue` rethrows without the error's type, so carry it in a result.
            try Self.$scopedMode.withValue(mode) {
                Swift.Result(catching: operation)
            }.get()
        }

    /// Performs an asynchronous operation with a temporary logging mode.
    ///
    /// The mode is scoped to the current task hierarchy and does not replace the
    /// shared default mode. It replaces the mode of an outer scope, and does not
    /// add loggers to it. The operation runs on the caller's actor.
    ///
    /// The scope does not reach work started with `Task.detached` or on a
    /// dispatch queue, which uses the shared default mode.
    ///
    /// - Parameters:
    ///   - mode: The mode to use while `operation` runs.
    ///   - operation: The operation to perform.
    /// - Returns: The value returned by `operation`.
    /// - Throws: The error thrown by `operation`, with its type.
    /// - Since: 1.0.0
    public nonisolated(nonsending) func withMode<Result, Failure: Swift.Error>(
        _ mode: Mode,
        operation: nonisolated(nonsending) () async throws(Failure) -> Result) async throws(Failure) -> Result {
            try await Self.$scopedMode.withValue(mode) { () async -> Swift.Result<Result, Failure> in
                do throws(Failure) {
                    return .success(try await operation())
                } catch {
                    return .failure(error)
                }
            }.get()
        }
}
