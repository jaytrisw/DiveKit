import IssueReporting
import os

extension Mock {
    /// The results a mock was given and the calls it received.
    final class Recorder: Sendable {
        private let logs: OSAllocatedUnfairLock<[Key: any Sendable]> = .init(initialState: [:])
        private let unstubbed: Unstubbed

        init(unstubbed: Unstubbed) {
            self.unstubbed = unstubbed
        }

        /// Records a call and returns its result.
        ///
        /// Conforming methods rely on the default for `function`, which matches
        /// the method of the same name in the mock's `Members`.
        func record<Input: Sendable, Output: Sendable, Failure: Swift.Error>(
            _ input: Input,
            function: String = #function,
            unstubbed calculate: () throws(Failure) -> Output) throws(Failure) -> Output {
                let stubbed: Result<Output, Failure>? = withLog(of: function) { (log: inout Log<Input, Output, Failure>) in
                    log.nextResult(for: input)
                }
                if stubbed == nil, unstubbed == .fails {
                    reportIssue("\(function) was called without a matching result from `given`. Input: \(input)")
                }
                let output = stubbed ?? Result(catching: calculate)
                withLog(of: function) { (log: inout Log<Input, Output, Failure>) in
                    log.calls.append(.init(input: input, output: output))
                }
                return try output.get()
            }

        func stub<Input: Sendable, Output: Sendable, Failure: Swift.Error>(
            _ function: String,
            matching matches: @escaping @Sendable (Input) -> Bool,
            with result: Result<Output, Failure>) {
                withLog(of: function) { (log: inout Log<Input, Output, Failure>) in
                    log.stubs.append(.init(matches: matches, result: result))
                }
            }

        func calls<Input: Sendable, Output: Sendable, Failure: Swift.Error>(
            of function: String) -> [Call<Input, Output, Failure>] {
                withLog(of: function) { $0.calls }
            }
    }
}

private extension Mock.Recorder {
    /// Identifies a log by its types as well as its name, because a generic
    /// member has a different log for each gas.
    struct Key: Hashable {
        let function: String
        let log: ObjectIdentifier
    }

    struct Stub<Input: Sendable, Output: Sendable, Failure: Swift.Error>: Sendable {
        let matches: @Sendable (Input) -> Bool
        let result: Result<Output, Failure>
    }

    struct Log<Input: Sendable, Output: Sendable, Failure: Swift.Error>: Sendable {
        var stubs: [Stub<Input, Output, Failure>] = []
        var calls: [Mock.Call<Input, Output, Failure>] = []

        /// Uses matching stubs in order, and keeps the last one.
        mutating func nextResult(for input: Input) -> Result<Output, Failure>? {
            let matching = stubs.indices.filter { stubs[$0].matches(input) }
            guard let next = matching.first else { return nil }
            return matching.count > 1 ? stubs.remove(at: next).result : stubs[next].result
        }
    }

    func withLog<Input: Sendable, Output: Sendable, Failure: Swift.Error, Value: Sendable>(
        of function: String,
        _ body: @Sendable (inout Log<Input, Output, Failure>) -> Value) -> Value {
            let key = Key(function: function, log: ObjectIdentifier(Log<Input, Output, Failure>.self))
            return logs.withLock { logs in
                var log = logs[key] as? Log<Input, Output, Failure> ?? .init()
                defer { logs[key] = log }
                return body(&log)
            }
        }
}
