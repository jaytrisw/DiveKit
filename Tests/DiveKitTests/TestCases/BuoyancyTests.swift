import Testing
@testable import DiveKit
import DiveKitTestSupport

@Suite("Buoyancy", .tags(.buoyancy))
struct BuoyancyTests {
    @Test(arguments: [
        (value: 0.0, expected: Buoyancy.neutral),
        (42, .positive(42)),
        (-42, .negative(42))
    ])
    func initialization(value: Double, expected: Buoyancy) async {
        await given {
            value
        } when: { value in
            Buoyancy(value)
        } then: { _, buoyancy in
            #expect(buoyancy == expected)
        }
    }
}
