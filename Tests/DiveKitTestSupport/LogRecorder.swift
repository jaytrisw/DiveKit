import DiveKit
import os

/// A logger that stores the entries it receives.
package final class LogRecorder: Log.Logger {
    private let stored: OSAllocatedUnfairLock<[Log.Entry]> = .init(initialState: [])

    package var entries: [Log.Entry] {
        stored.withLock { $0 }
    }

    package init() {}

    package func log(_ entry: Log.Entry) {
        stored.withLock { $0.append(entry) }
    }
}
