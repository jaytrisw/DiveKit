import DiveKitCore

package extension Log {
    /// Performs a calculation and logs one entry for its result or error.
    ///
    /// Every public calculator method that calculates a result uses this. The
    /// descriptions are built only while logging is enabled, and the result or
    /// error is passed on unchanged.
    ///
    /// ```swift
    /// let callSite: CallSite = .from(self)
    /// return try Log.standard.calculation(callSite, configuration, [depth]) { () throws(DiveKit.Error) in
    ///     try configuration.atmospheresAbsolute(at: depth, callSite)
    /// }
    /// ```
    ///
    /// - Parameters:
    ///   - callSite: The method that was called, as its errors report it.
    ///   - configuration: The configuration of the calculation.
    ///   - settings: Other values that the calculator holds and uses.
    ///   - inputs: The method's arguments, in the order of its parameters.
    ///   - calculate: The calculation.
    /// - Returns: The value returned by `calculate`.
    /// - Throws: The error thrown by `calculate`.
    /// - Since: 1.0.0
    func calculation<Result: LogDescribable>(
        _ callSite: CallSite,
        _ configuration: Configuration,
        settings: @autoclosure () -> [any LogDescribable] = [],
        _ inputs: @autoclosure () -> [any LogDescribable],
        _ calculate: () throws(Error) -> Result) throws(Error) -> Result {
            guard case let .enabled(loggers) = mode, !loggers.isEmpty else { return try calculate() }
            let context = Context(loggers: loggers, callSite: callSite, setup: [configuration] + settings(), inputs: inputs())
            return try Swift.Result(catching: calculate)
                .logSuccess(in: context)
                .logFailure(in: context)
                .get()
        }

    /// Performs a step and logs one entry if it throws.
    ///
    /// Use this in a method that forwards to another calculator method, which
    /// logs the result.
    ///
    /// ```swift
    /// let callSite: CallSite = .from(self)
    /// let blended = try Log.standard.failure(callSite, configuration, [depth, blend]) { () throws(DiveKit.Error) in
    ///     try blend.blend(callSite)
    /// }
    /// ```
    ///
    /// - Parameters:
    ///   - callSite: The method that was called, as its errors report it.
    ///   - configuration: The configuration of the calculation.
    ///   - inputs: The method's arguments, in the order of its parameters.
    ///   - calculate: The step that can throw.
    /// - Returns: The value returned by `calculate`.
    /// - Throws: The error thrown by `calculate`.
    /// - Since: 1.0.0
    func failure<Result>(
        _ callSite: CallSite,
        _ configuration: Configuration,
        _ inputs: @autoclosure () -> [any LogDescribable],
        _ calculate: () throws(Error) -> Result) throws(Error) -> Result {
            guard case let .enabled(loggers) = mode, !loggers.isEmpty else { return try calculate() }
            return try Swift.Result(catching: calculate)
                .logFailure(in: .init(loggers: loggers, callSite: callSite, setup: [configuration], inputs: inputs()))
                .get()
        }
}

/// Where an entry goes, and what it says besides its outcome.
private struct Context {
    let loggers: [any Log.Logger]
    let callSite: CallSite
    let setup: [any LogDescribable]
    let inputs: [any LogDescribable]

    /// Logs an entry with the outcome before the inputs, because OSLog cuts the
    /// end of a long line.
    func log(_ level: Log.Level, _ outcome: String) {
        let entry = Log.Entry(level: level, callSite: callSite, message: "\(setup.text): \(outcome) for [\(inputs.text)]")
        loggers.forEach { $0.log(entry) }
    }
}

private extension [any LogDescribable] {
    var text: String {
        map(\.logDescription).joined(separator: ", ")
    }
}

private extension Result where Failure == DiveKitCore.Error {
    /// Logs an error, and returns the result unchanged.
    func logFailure(in context: Context) -> Self {
        if case let .failure(error) = self {
            context.log(.error, "threw \(error.logDescription)")
        }
        return self
    }
}

private extension Result where Success: LogDescribable, Failure == DiveKitCore.Error {
    /// Logs a value, and returns the result unchanged.
    func logSuccess(in context: Context) -> Self {
        if case let .success(value) = self {
            context.log(.debug, "returned \(value.logDescription)")
        }
        return self
    }
}
