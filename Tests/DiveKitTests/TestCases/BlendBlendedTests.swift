import Testing
@testable import DiveKit
import DiveKitTestSupport

@Suite("Blend Blended", .tags(.blend))
struct BlendBlendedTests {

    @Test
    func fraction() async throws {
        try await given {
            try Blend().filling(with: Oxygen()).blend()
        } when: { blend in
            try blend.fractionalPressure(of: .oxygen)
        } then: { _, result in
            #expect(result.value == 1.0)
            #expect(result.gas == .oxygen)
        }
    }

    @Test
    func fractionGasNotInBlend() async throws {
        try await given {
            try Blend().filling(with: .nitrogen).blend()
        } when: { blend in
            try blend.fractionalPressure(of: .oxygen)
        } then: { _, result in
            #expect(result.value == 0)
            #expect(result.gas == .oxygen)
        }
    }

    @Test
    func initializationWithParameterPacks() async throws {
        try await given {
            try FractionalPressure(of: .oxygen, fractionalPressure: 1)
        } when: { oxygen in
            Blend<Blended>(oxygen)
        } then: { oxygen, result in
            let stored = try result.fractionalPressure(of: .oxygen)
            #expect(stored == oxygen)
            #expect(result.components().count == 1)
        }
    }

    @Test
    func totalPressureIgnoresInsertionOrderOfSameTypeGases() async {
        await given {
            [0.1, 0.2, 0.3, 0.0123456789, 0.07, 0.31]
        } when: { fractions in
            let (gas0, gas1, gas2, gas3, gas4, gas5) = (
                Mixture(id: 0), Mixture(id: 1), Mixture(id: 2),
                Mixture(id: 3), Mixture(id: 4), Mixture(id: 5))
            let forward = Blend<Unblended>(
                (gas0, fractions[0]), (gas1, fractions[1]), (gas2, fractions[2]),
                (gas3, fractions[3]), (gas4, fractions[4]), (gas5, fractions[5]))
            let reversed = Blend<Unblended>(
                (gas5, fractions[5]), (gas4, fractions[4]), (gas3, fractions[3]),
                (gas2, fractions[2]), (gas1, fractions[1]), (gas0, fractions[0]))
            let shuffled = Blend<Unblended>(
                (gas2, fractions[2]), (gas5, fractions[5]), (gas0, fractions[0]),
                (gas4, fractions[4]), (gas1, fractions[1]), (gas3, fractions[3]))
            return (forward: forward.totalPressure, reversed: reversed.totalPressure, shuffled: shuffled.totalPressure)
        } then: { fractions, totalPressure in
            let expected = fractions.sorted().reduce(0, +)
            #expect(totalPressure.forward == expected)
            #expect(totalPressure.reversed == expected)
            #expect(totalPressure.shuffled == expected)
        }
    }
}

private struct Mixture: GasRepresentable {
    let id: Int

    var metabolism: Metabolism { .inert }
    var narcoticPotency: NarcoticPotency { .relative(0) }
}
