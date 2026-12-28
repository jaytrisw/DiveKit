import DiveKit
import DiveKitTestSupport
import os
import Testing

/// Uses only what a client that imports DiveKit and `os` can name.
///
/// This file compiles only while DiveKit has no type of its own named `Logger`,
/// which would make the name ambiguous next to `os`.
@Suite("Log public interface", .tags(.logging))
struct LogPublicInterfaceTests {
    @Test func clientsCanWriteALogger() async throws {
        try await given {
            ClientLogger()
        } when: { logger in
            try Log.standard.withMode(.enabled(logger)) {
                try PhysicsCalculator(.metric, water: .salt).atmospheresAbsolute(at: 30)
            }
        } then: { logger, _ in
            #expect(logger.lines.count == 1)
            #expect(logger.lines.first?.hasPrefix("debug PhysicsCalculator.atmospheresAbsolute(at:) metric") == true)
        }
    }

    @Test func clientsCanUseTheirOwnOSLogLogger() async {
        await given {
            let logger: Logger = .init(subsystem: "com.example.app", category: "DiveKit")
            return [Log.Mode.disabled, .enabled, .enabled(logger), .enabled(logger, .diveKit), .enabled([logger])]
        } when: { (modes: [Log.Mode]) in
            modes.map { mode in
                switch mode {
                    case .disabled: 0
                    case let .enabled(loggers): loggers.count
                }
            }
        } then: { _, counts in
            #expect(counts == [0, 1, 1, 2, 1])
        }
    }
}

private final class ClientLogger: Log.Logger {
    private let stored = OSAllocatedUnfairLock<[String]>(initialState: [])

    var lines: [String] {
        stored.withLock { $0 }
    }

    func log(_ entry: Log.Entry) {
        stored.withLock { $0.append("\(entry.level) \(entry.callSite) \(entry.message)") }
    }
}
