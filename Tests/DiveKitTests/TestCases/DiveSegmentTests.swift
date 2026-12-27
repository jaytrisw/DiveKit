import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Dive segment", .tags(.technicalDiving))
struct DiveSegmentTests {
    static let callSite: CallSite = "DiveSegment.init(start:end:duration:blend:)"

    @Test(arguments: [
        (start: -1.0, end: 0.0, duration: 1.0, expected: Error.negative(.depth(.init(-1)), Self.callSite), key: "dive.kit.error.negative.depth"),
        (start: 0.0, end: -2.0, duration: 1.0, expected: .negative(.depth(.init(-2)), Self.callSite), key: "dive.kit.error.negative.depth"),
        (start: 0.0, end: 0.0, duration: -1.0, expected: .negative(.minutes(.init(-1)), Self.callSite), key: "dive.kit.error.negative.minutes"),
        (start: .infinity, end: 0.0, duration: 1.0,
         expected: .range(.upperBound(.infinity, .greatestFiniteMagnitude), Self.callSite), key: "dive.kit.error.range.upper.bound"),
        (start: 0.0, end: -.infinity, duration: 1.0,
         expected: .range(.upperBound(-.infinity, .greatestFiniteMagnitude), Self.callSite), key: "dive.kit.error.range.upper.bound"),
        (start: 0.0, end: 0.0, duration: .infinity,
         expected: .range(.upperBound(.infinity, .greatestFiniteMagnitude), Self.callSite), key: "dive.kit.error.range.upper.bound")
    ])
    func rejectsInvalidValues(
        start: Double,
        end: Double,
        duration: Double,
        expected: Error,
        key: String) async throws {
            try await given {
                (start: Depth(start), end: Depth(end), duration: Minutes(duration))
            } when: { input in
                try expectThrowsError(
                    when: try DiveSegment(start: input.start, end: input.end, duration: input.duration, blend: .air),
                    then: expected) { error in
                        #expect(error.localizationValue == .init(key))
                    }
            }
        }

    @Test(arguments: [
        (start: Double.nan, end: 0.0, duration: 1.0),
        (start: 0.0, end: .nan, duration: 1.0),
        (start: 0.0, end: 0.0, duration: .nan)
    ])
    func rejectsNaN(start: Double, end: Double, duration: Double) async throws {
        try await given {
            (start: Depth(start), end: Depth(end), duration: Minutes(duration))
        } when: { input in
            expectThrowsNaNUpperBound(
                when: try DiveSegment(start: input.start, end: input.end, duration: input.duration, blend: .air),
                callSite: Self.callSite)
        }
    }

    @Test
    func acceptsZeroLength() async throws {
        try await given {
            Minutes(0)
        } when: { duration in
            try DiveSegment(start: .init(0), end: .init(0), duration: duration, blend: .air)
        } then: { duration, segment in
            #expect(segment.duration == duration)
        }
    }
}
