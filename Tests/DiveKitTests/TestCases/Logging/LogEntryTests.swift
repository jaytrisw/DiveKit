import DiveKitTestSupport
import Testing
@_spi(Experimental) @testable import DiveKit

/// Checks that every calculator method logs one entry, and that logging does
/// not change what the method returns or throws.
@Suite("Log entries", .tags(.logging))
struct LogEntryTests {
    @Test(arguments: LoggedCall.successes)
    func successLogsOneEntry(call: LoggedCall) async {
        await given {
            LogRecorder()
        } when: { recorder in
            call.compare(recorder)
        } then: { recorder, outcome in
            #expect(outcome == .init(isFailure: false, isUnchanged: true))
            #expect(recorder.entries.map(\.callSite) == [call.callSite])
            #expect(recorder.entries.map(\.level) == [.debug])
            #expect(recorder.entries.allSatisfy { $0.message.contains(": returned ") })
            #expect(recorder.entries.first?.message.hasSuffix(call.inputs) == true)
        }
    }

    @Test(arguments: LoggedCall.failures)
    func failureLogsOneEntry(call: LoggedCall) async {
        await given {
            LogRecorder()
        } when: { recorder in
            call.compare(recorder)
        } then: { recorder, outcome in
            #expect(outcome == .init(isFailure: true, isUnchanged: true))
            #expect(recorder.entries.map(\.callSite) == [call.callSite])
            #expect(recorder.entries.map(\.level) == [.error])
            #expect(recorder.entries.allSatisfy { $0.message.contains(": threw ") })
        }
    }

    @Test func everyMethodIsCovered() async {
        await given {
            (successes: LoggedCall.successes, failures: LoggedCall.failures)
        } when: { calls in
            (
                successes: calls.successes.count,
                failures: calls.failures.count,
                callSites: Set(calls.failures.map(\.callSite.description)).count)
        } then: { _, count in
            #expect(count.successes == 26)
            #expect(count.failures == 26)
            // Two pairs of methods differ only in the type of their blend, so each pair shares a call site.
            #expect(count.callSites == 24)
        }
    }

    @Test func everyLoggerReceivesTheEntry() async throws {
        try await given {
            (first: LogRecorder(), second: LogRecorder())
        } when: { input in
            try Log.standard.withMode(.enabled(input.first, input.second)) {
                try PhysicsCalculator(.metric, water: .salt).atmospheresAbsolute(at: 30)
            }
        } then: { input, _ in
            #expect(input.first.entries.count == 1)
            #expect(input.first.entries == input.second.entries)
        }
    }

    @Test func loggerCanCalculateInADisabledScope() async throws {
        try await given {
            CalculatingLogger()
        } when: { logger in
            try Log.standard.withMode(.enabled(logger)) {
                try PhysicsCalculator(.metric, water: .salt).atmospheresAbsolute(at: 30)
            }
        } then: { logger, _ in
            #expect(logger.recorder.entries.count == 1)
        }
    }

    @Test(arguments: [Log.Mode.disabled, .enabled([])])
    func nothingIsDescribedWithoutALogger(mode: Log.Mode) async throws {
        try await given {
            Configuration(units: .metric, water: .salt)
        } when: { configuration in
            var descriptions = 0
            try Log.standard.withMode(mode) { () throws(DiveKit.Error) in
                _ = try Log.standard.calculation("Calculator.method()", configuration, { descriptions += 1; return [] }()) { Depth(1) }
                _ = try Log.standard.failure("Calculator.method()", configuration, { descriptions += 1; return [] }()) { Depth(1) }
            }
            return descriptions
        } then: { _, descriptions in
            #expect(descriptions == 0)
        }
    }
}

/// A logger that uses a calculator, as its documentation allows.
private struct CalculatingLogger: Log.Logger {
    let recorder = LogRecorder()

    func log(_ entry: Log.Entry) {
        recorder.log(entry)
        Log.standard.withMode(.disabled) {
            _ = try? PhysicsCalculator(.metric, water: .salt).atmospheresAbsolute(at: 10)
        }
    }
}
