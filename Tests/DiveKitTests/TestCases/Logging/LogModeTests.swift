import DiveKitTestSupport
import os
import Testing
@testable import DiveKit

@Suite("Log mode", .tags(.logging))
struct LogModeTests {
    @Test func loggingIsDisabledByDefault() async {
        await given {
            Log()
        } when: { log in
            log.mode
        } then: { _, mode in
            #expect(mode.loggers == nil)
        }
    }

    @Test func setReplacesTheSharedDefault() async {
        await given {
            (log: Log(), recorder: LogRecorder())
        } when: { input in
            input.log.set(.enabled(input.recorder))
            return input.log.mode
        } then: { input, mode in
            #expect(mode.recorders == [ObjectIdentifier(input.recorder)])
            input.log.set(.disabled)
            #expect(input.log.mode.loggers == nil)
        }
    }

    @Test func enabledUsesOneOSLogLogger() async {
        await given {
            Log.Mode.enabled
        } when: { mode in
            mode.loggers
        } then: { _, loggers in
            #expect(loggers?.count == 1)
            #expect(loggers?.first is os.Logger)
        }
    }

    @Test func enabledKeepsTheOrderOfItsLoggers() async {
        await given {
            (first: LogRecorder(), second: LogRecorder())
        } when: { input in
            [
                Log.Mode.enabled(input.first, input.second),
                Log.Mode.enabled([input.first, input.second])
            ]
        } then: { input, modes in
            for mode in modes {
                #expect(mode.recorders == [ObjectIdentifier(input.first), ObjectIdentifier(input.second)])
            }
        }
    }
}

private extension Log.Mode {
    /// The loggers, or `nil` when logging is disabled.
    var loggers: [any Log.Logger]? {
        guard case let .enabled(loggers) = self else { return nil }
        return loggers
    }

    /// The identity of each logger that is a recorder, in order.
    var recorders: [ObjectIdentifier]? {
        loggers?.compactMap { $0 as? LogRecorder }.map(ObjectIdentifier.init)
    }
}
