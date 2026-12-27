import DiveKit
import DiveKitMocks
import DiveKitTestSupport
import Testing

/// What every mock shares, tested through one calculator.
@Suite("Mock stubs and verification", .tags(.mocks))
struct MockTests {
    private let configuration = Configuration(units: .metric, water: .salt)

    // MARK: Given

    @Test
    func matchingResultsAreUsedInOrderAndTheLastIsKept() async throws {
        try await given {
            PhysicsCalculatorMock(configuration: configuration)
        } when: { mock in
            given(mock)
                .gaugePressure(at: .any).willReturn(pressure(1))
                .gaugePressure(at: .value(10)).willReturn(pressure(2))
                .gaugePressure(at: .any).willReturn(pressure(3))
            return try [30, 30, 10, 30].map { try mock.gaugePressure(at: .init($0)).result.value }
        } then: { _, values in
            #expect(values == [1, 3, 2, 3])
        }
    }

    @Test
    func givenErrorIsThrownAndRecorded() async throws {
        try await given {
            (mock: PhysicsCalculatorMock(configuration: configuration), error: DiveKit.Error.negative(.depth(-1), .mock()))
        } when: { input in
            given(input.mock).gaugePressure(at: .any).willThrow(input.error)
            return Result { try input.mock.gaugePressure(at: 30) }
        } then: { input, result in
            try expectThrowsError(when: result.get(), then: input.error)
            #expect(verify(input.mock).gaugePressure(at: .any).calls.map(\.output) == [.failure(input.error)])
            #expect(CallSite.mock("Planner").description == "Planner")
        }
    }

    // MARK: Calls with no given result

    @Test
    func callWithoutAGivenResultFailsTheTestAndCalculates() async throws {
        try await given {
            PhysicsCalculatorMock(configuration: configuration)
        } when: { mock in
            given(mock).gaugePressure(at: .value(10)).willReturn(pressure(-1))
            var value: Double?
            try withKnownIssue {
                value = try mock.gaugePressure(at: 30).result.value
            } matching: { issue in
                issue.comments.contains { $0.rawValue.contains("gaugePressure(at:) was called without a matching result") }
            }
            return value
        } then: { mock, value in
            #expect(value == 3)
            verify(mock).gaugePressure(at: .value(30)).called(.once)
        }
    }

    @Test
    func errorOfTheRealCalculatorIsThrownAndRecorded() async throws {
        try await given {
            PhysicsCalculatorMock(configuration: configuration, unstubbed: .calculates)
        } when: { mock in
            Result { try mock.gaugePressure(at: -1) }
        } then: { mock, result in
            let error = DiveKit.Error.negative(.depth(-1), .mock("PhysicsCalculator.gaugePressure(at:)"))
            try expectThrowsError(when: result.get(), then: error)
            #expect(verify(mock).gaugePressure(at: .any).calls.map(\.output) == [.failure(error)])
        }
    }

    // MARK: Verify

    @Test
    func callsHoldInputAndOutputInOrder() async throws {
        try await given {
            PhysicsCalculatorMock(configuration: configuration, unstubbed: .calculates)
        } when: { (mock: PhysicsCalculatorMock) in
            _ = try mock.pressureChange(from: 0, to: 10)
            _ = try mock.pressureChange(from: 5, to: 20)
            return verify(mock).pressureChange(from: .any, to: .any).calls
        } then: { _, calls in
            #expect(calls.map(\.input.firstDepth) == [0, 5])
            #expect(calls.map(\.input.secondDepth) == [10, 20])
            try #expect(calls.map { try $0.output.get().result.value } == [1, 1.5])
        }
    }

    @Test
    func wrongNumberOfCallsFailsTheTestWhereItIsVerified() async throws {
        try await given {
            PhysicsCalculatorMock(configuration: configuration, unstubbed: .calculates)
        } when: { mock in
            try mock.gaugePressure(at: 30)
        } then: { mock, _ in
            withKnownIssue {
                verify(mock).gaugePressure(at: .value(10)).called(.atLeast(1))
            } matching: { issue in
                issue.sourceLocation?.fileID == #fileID && issue.comments.contains {
                    $0.rawValue.contains("Expected at least 1 matching call(s) of gaugePressure(at:), but there were 0. Recorded calls: 1")
                }
            }
        }
    }

    @Test(arguments: [
        (count: Mock.Count.once, description: "exactly 1", passing: [1]),
        (count: .never, description: "exactly 0", passing: [0]),
        (count: 2, description: "exactly 2", passing: [2]),
        (count: .atLeast(1), description: "at least 1", passing: [1, 2]),
        (count: .atMost(1), description: "at most 1", passing: [0, 1])
    ])
    func countAcceptsOnlyTheExpectedNumberOfCalls(count: Mock.Count, description: String, passing: [Int]) async throws {
        #expect(count.description == description)
        for calls in 0...2 {
            try await given {
                PhysicsCalculatorMock(configuration: configuration, unstubbed: .calculates)
            } when: { mock in
                for _ in 0..<calls { _ = try mock.gaugePressure(at: 30) }
            } then: { mock, _ in
                withKnownIssue {
                    verify(mock).gaugePressure(at: .any).called(count)
                } when: {
                    !passing.contains(calls)
                }
            }
        }
    }

    @Test
    func concurrentCallsAreAllRecorded() async throws {
        await given {
            PhysicsCalculatorMock(configuration: configuration, unstubbed: .calculates)
        } when: { mock in
            await withTaskGroup(of: Void.self) { group in
                for _ in 0..<500 {
                    group.addTask { _ = try? mock.gaugePressure(at: 30) }
                }
            }
        } then: { mock, _ in
            verify(mock).gaugePressure(at: .any).called(500)
        }
    }

    private func pressure(_ value: Double) -> Calculation<DecimalResult<Pressure>> {
        .mock(value, unit: .atmospheres, configuration: configuration)
    }
}
