import Testing
@_spi(Experimental) import DiveKit
import DiveKitTestSupport

/// Uses only what a client of `@_spi(Experimental) import DiveKit` can name.
@Suite("Helium public interface", .tags(.technicalDiving))
struct HeliumPublicInterfaceTests {
    @Test
    func heliumCanBeCreatedAndReadThroughDiveKit() async {
        await given {
            Helium()
        } when: { helium in
            (metabolism: helium.metabolism, narcoticPotency: helium.narcoticPotency)
        } then: { helium, result in
            #expect(helium == .helium)
            #expect(result.metabolism == .inert)
            #expect(result.narcoticPotency == .none)
        }
    }
}
