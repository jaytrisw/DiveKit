import DiveKit
import DiveKitMocks
import DiveKitTestSupport
import Foundation
import Testing

@Suite("Localization resolver mock", .tags(.mocks, .localization))
struct LocalizationResolverMockTests {
    @Test
    func givenStringIsFormatted() async {
        await given {
            LocalizationResolver.Mock()
        } when: { mock in
            given(mock).resolve().willReturn("30.000 fathoms")
            return Self.formattedDepth(using: mock)
        } then: { mock, string in
            #expect(string == "30 fathoms")
            verify(mock)
                .resolve(key: .value(Self.key), arguments: .value([30]), locale: .value(Self.locale)).called(.once)
                .resolve(key: .value("dive.kit.other")).called(.never)
                .resolve(arguments: .value([])).called(.never)
                .resolve(locale: .value(.init(identifier: "de_DE"))).called(.never)
        }
    }

    @Test
    func unstubbedCallsUseTheOriginal() async {
        await given {
            LocalizationResolver.Mock(unstubbed: .calculates)
        } when: { mock in
            Self.formattedDepth(using: mock)
        } then: { mock, string in
            #expect(string == "30 ft")
            #expect(verify(mock).resolve().calls.map(\.output) == [.success("30.000 ft")])
        }
    }

    private static let key = "dive.kit.unit.depth.imperial.description.short.quantity"
    private static let locale = Locale(identifier: "en_US")

    private static func formattedDepth(using mock: LocalizationResolver.Mock) -> String {
        Localization.standard.withResolver(mock.resolver) {
            Localization.standard.withLocale(locale) {
                Depth(30).formatted(.depth(.feet, style: .short).precision(.fractionLength(0)))
            }
        }
    }
}
