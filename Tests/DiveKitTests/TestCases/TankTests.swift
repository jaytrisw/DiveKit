import Testing
@testable import DiveKit
import DiveKitTestSupport

@Suite("Tank", .tags(.tank))
struct TankTests {

    @Test
    func initializeWithUnblended() async throws {
        try await given {
            (blend: try Blend<Unblended>(.init(of: .oxygen, fractionalPressure: 1)),
             size: Tank.Size(volume: 40, ratedPressure: 3000, unit: .cubicFeet))
        } when: { input in
            try Tank(blend: input.blend, size: input.size)
        } then: { input, tank in
            let oxygen = try tank.blend.fractionalPressure(of: .oxygen)
            #expect(oxygen.value == 1)
            #expect(tank.blend.totalPressure == 1.0)
            #expect(tank.size == input.size)
        }
    }

    @Test(.tags(.error))
    func initializeWithUnblendedThrows() async throws {
        try await given {
            let blend = try Blend<Unblended>(.init(of: .oxygen, fractionalPressure: 0.5))
            let size = Tank.Size(volume: 40, ratedPressure: 3000, unit: .cubicFeet)
            let expectedError = Error.blend(.totalPressure(0.5, blend), "Tank.init(blend:size:)")
            return (blend: blend, size: size, expectedError: expectedError)
        } when: { input in
            try expectThrowsError(
                when: try Tank(blend: input.blend, size: input.size),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.blend.total.pressure")
                }
        }
    }
}
