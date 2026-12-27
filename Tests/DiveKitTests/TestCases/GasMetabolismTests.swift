import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Gas metabolism", .tags(.technicalDiving))
struct GasMetabolismTests {
    @Test
    func builtInGasesDeclareTheirMetabolism() async {
        await given {
            (oxygen: Oxygen.oxygen, nitrogen: Nitrogen.nitrogen, helium: Helium.helium)
        } when: { gases in
            (oxygen: gases.oxygen.metabolism,
             nitrogen: gases.nitrogen.metabolism,
             helium: gases.helium.metabolism)
        } then: { _, metabolism in
            #expect(metabolism.oxygen == .metabolic)
            #expect(metabolism.nitrogen == .inert)
            #expect(metabolism.helium == .inert)
        }
    }

    @Test
    func builtInGasesDeclareTheirNarcoticPotency() async {
        await given {
            (oxygen: Oxygen.oxygen, nitrogen: Nitrogen.nitrogen, helium: Helium.helium)
        } when: { gases in
            (oxygen: gases.oxygen.narcoticPotency,
             nitrogen: gases.nitrogen.narcoticPotency,
             helium: gases.helium.narcoticPotency)
        } then: { _, potency in
            #expect(potency.oxygen == .none)
            #expect(potency.nitrogen == .nitrogen)
            #expect(potency.helium == .none)
        }
    }

    @Test
    func narcoticPotencyComparesByValue() async {
        await given {
            NarcoticPotency.relative(0)
        } when: { potency in
            Set([potency, .none])
        } then: { potency, distinct in
            #expect(potency == .none)
            #expect(distinct.count == 1)
            #expect(NarcoticPotency.nitrogen == .relative(1))
            #expect(NarcoticPotency.relative(2.3) != .relative(1))
        }
    }

    @Test(.tags(.error, .localization))
    func metabolicGasErrorHasLocalizedDescription() async {
        await withTestLocalization(.test) {
            await given {
                DiveKit.Error.gas(.metabolic(Oxygen()), #function)
            } when: { sut in
                sut.localizedDescription
            } then: { _, result in
                #expect(result == "Gas must be inert to be tracked by a tissue compartment")
            }
        }
    }
}
