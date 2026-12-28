import DiveKitTestSupport
import Foundation
import os
import Testing
@testable import DiveKit

/// Checks which work sees the mode of a scope, and that a scope keeps the
/// error type and the actor of its operation.
@Suite("Log scopes", .tags(.logging))
struct LogScopeTests {
    @Test func scopeAppliesOnlyWhileItsOperationRuns() async {
        await given {
            LogRecorder()
        } when: { recorder in
            (
                inside: Log.standard.withMode(.enabled(recorder)) { Log.standard.mode.isEnabled },
                outside: Log.standard.mode.isEnabled)
        } then: { _, isEnabled in
            #expect(isEnabled.inside)
            #expect(!isEnabled.outside)
        }
    }

    @Test func childTasksSeeTheScope() async {
        await given {
            LogRecorder()
        } when: { recorder in
            await Log.standard.withMode(.enabled(recorder)) {
                async let child = Log.standard.mode.isEnabled
                let grouped = await withTaskGroup(of: Bool.self) { group in
                    group.addTask { Log.standard.mode.isEnabled }
                    return await group.allSatisfy { $0 }
                }
                return [await child, grouped, await Task { Log.standard.mode.isEnabled }.value]
            }
        } then: { _, isEnabled in
            #expect(isEnabled == [true, true, true])
        }
    }

    @Test func detachedWorkUsesTheSharedDefault() async {
        await given {
            LogRecorder()
        } when: { recorder in
            await Log.standard.withMode(.enabled(recorder)) {
                let detached = await Task.detached { Log.standard.mode.isEnabled }.value
                let queued = await withCheckedContinuation { continuation in
                    DispatchQueue.global().async { continuation.resume(returning: Log.standard.mode.isEnabled) }
                }
                return [detached, queued]
            }
        } then: { _, isEnabled in
            #expect(isEnabled == [false, false])
        }
    }

    @Test func detachedWorkSeesAnEnabledSharedDefault() async {
        await given {
            Log()
        } when: { log in
            log.set(.enabled(LogRecorder()))
            return await Task.detached { log.mode.isEnabled }.value
        } then: { _, isEnabled in
            #expect(isEnabled)
        }
    }

    @Test func innerScopeReplacesTheOuterOne() async throws {
        try await given {
            (outer: LogRecorder(), inner: LogRecorder())
        } when: { input in
            try Log.standard.withMode(.enabled(input.outer)) {
                try Self.calculate(at: 10)
                try Log.standard.withMode(.enabled(input.inner)) { try Self.calculate(at: 20) }
                try Log.standard.withMode(.disabled) { try Self.calculate(at: 30) }
                try Self.calculate(at: 40)
            }
        } then: { input, _ in
            #expect(input.outer.entries.count == 2)
            #expect(input.inner.entries.count == 1)
        }
    }

    @Test func concurrentScopesDoNotShareEntries() async {
        await given {
            (first: LogRecorder(), second: LogRecorder())
        } when: { input in
            await withTaskGroup(of: Void.self) { group in
                for (recorder, count) in [(input.first, 50), (input.second, 70)] {
                    group.addTask {
                        await Log.standard.withMode(.enabled(recorder)) {
                            for _ in 0..<count {
                                try? Self.calculate(at: 10)
                                await Task.yield()
                            }
                        }
                    }
                }
            }
        } then: { input, _ in
            #expect(input.first.entries.count == 50)
            #expect(input.second.entries.count == 70)
        }
    }

    @Test func scopeKeepsTheErrorType() async {
        await given {
            Depth(-1)
        } when: { depth in
            do throws(DiveKit.Error) {
                try Self.calculateInScope(at: depth)
                return nil
            } catch {
                return error
            }
        } then: { (_, error: DiveKit.Error?) in
            #expect(error == .negative(.depth(-1), "PhysicsCalculator.atmospheresAbsolute(at:)"))
        }
    }

    @Test func asynchronousScopeKeepsTheErrorType() async {
        await given {
            Depth(-1)
        } when: { depth in
            do throws(DiveKit.Error) {
                try await Self.calculateInAsynchronousScope(at: depth)
                return nil
            } catch {
                return error
            }
        } then: { (_, error: DiveKit.Error?) in
            #expect(error == .negative(.depth(-1), "PhysicsCalculator.atmospheresAbsolute(at:)"))
        }
    }

    /// Uses state that is not `Sendable`, so it compiles only while the
    /// operation stays on the caller's actor.
    @MainActor
    @Test func asynchronousScopeStaysOnTheMainActor() async {
        final class Counter { var count = 0 }
        let counter = Counter()

        await Log.standard.withMode(.disabled) {
            MainActor.assertIsolated()
            counter.count += 1
            await Task.yield()
            MainActor.assertIsolated()
            counter.count += 1
        }

        #expect(counter.count == 2)
    }
}

private extension LogScopeTests {
    static func calculate(at depth: Depth) throws(DiveKit.Error) {
        _ = try PhysicsCalculator(.metric, water: .salt).atmospheresAbsolute(at: depth)
    }

    /// Compiles only while the scope throws its operation's error type.
    static func calculateInScope(at depth: Depth) throws(DiveKit.Error) {
        try Log.standard.withMode(.disabled) { () throws(DiveKit.Error) in
            try calculate(at: depth)
        }
    }

    /// Compiles only while the asynchronous scope throws its operation's error type.
    static func calculateInAsynchronousScope(at depth: Depth) async throws(DiveKit.Error) {
        try await Log.standard.withMode(.disabled) { () async throws(DiveKit.Error) in
            await Task.yield()
            try calculate(at: depth)
        }
    }
}

private extension Log.Mode {
    var isEnabled: Bool {
        guard case .enabled = self else { return false }
        return true
    }
}
