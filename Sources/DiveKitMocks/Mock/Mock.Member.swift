import DiveKitCore
import IssueReporting

public extension Mock {
    /// The calls of one member of a mock whose arguments meet some conditions.
    ///
    /// Each method returns the mock's members, so statements can be chained.
    ///
    /// - Since: 1.0.0
    struct Member<Phase, Members, Input: Sendable, Output: Sendable, Failure: Swift.Error> {
        let members: Members
        let recorder: Recorder
        let function: String
        let matches: @Sendable (Input) -> Bool
    }
}

public extension Mock.Member where Phase == Mock.Stubbing {
    /// Makes matching calls return a value.
    ///
    /// - Parameter output: The value to return.
    /// - Returns: The members of the mock.
    /// - Since: 1.0.0
    @discardableResult
    func willReturn(_ output: Output) -> Members {
        stub(.success(output))
    }
}

public extension Mock.Member where Phase == Mock.Stubbing, Failure == DiveKitCore.Error {
    /// Makes matching calls throw an error.
    ///
    /// ```swift
    /// given(mock)
    ///     .gaugePressure(at: .any)
    ///     .willThrow(.negative(.depth(-1), .mock()))
    /// ```
    ///
    /// - Parameter error: The error to throw.
    /// - Returns: The members of the mock.
    /// - Since: 1.0.0
    @discardableResult
    func willThrow(_ error: Failure) -> Members {
        stub(.failure(error))
    }
}

public extension Mock.Member where Phase == Mock.Verifying {
    /// The matching calls, in the order they were made.
    ///
    /// - Since: 1.0.0
    var calls: [Mock.Call<Input, Output, Failure>] {
        recorder.calls(of: function).filter { matches($0.input) }
    }

    /// Fails the test unless the number of matching calls is as expected.
    ///
    /// - Parameters:
    ///   - count: The expected number of calls.
    ///   - fileID: The file ID a failure is reported at.
    ///   - filePath: The file path a failure is reported at.
    ///   - line: The line a failure is reported at.
    ///   - column: The column a failure is reported at.
    /// - Returns: The members of the mock.
    /// - Since: 1.0.0
    @discardableResult
    func called(
        _ count: Mock.Count,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column) -> Members {
            let matching = calls.count
            if !count.includes(matching) {
                let recorded: [Mock.Call<Input, Output, Failure>] = recorder.calls(of: function)
                let inputs = recorded.map { "\n- \($0.input)" }.joined()
                reportIssue(
                    """
                    Expected \(count) matching call(s) of \(function), but there were \(matching). \
                    Recorded calls: \(recorded.count)\(inputs)
                    """,
                    fileID: fileID,
                    filePath: filePath,
                    line: line,
                    column: column)
            }
            return members
        }
}

private extension Mock.Member {
    func stub(_ result: Result<Output, Failure>) -> Members {
        recorder.stub(function, matching: matches, with: result)
        return members
    }
}
