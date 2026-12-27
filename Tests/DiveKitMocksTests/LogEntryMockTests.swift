import DiveKit
import DiveKitMocks
import DiveKitTestSupport
import Testing

@Suite("Log entry mock", .tags(.mocks, .logging))
struct LogEntryMockTests {
    @Test
    func mockKeepsItsValues() async {
        await given {
            LogRecorder()
        } when: { logger in
            logger.log(.mock(level: .error, callSite: .mock("Calculator.method()"), message: "threw"))
            logger.log(.mock())
        } then: { logger, _ in
            #expect(logger.entries.map(\.level) == [.error, .debug])
            #expect(logger.entries.map(\.callSite) == [.mock("Calculator.method()"), .mock()])
            #expect(logger.entries.map(\.message) == ["threw", "mock"])
        }
    }
}
