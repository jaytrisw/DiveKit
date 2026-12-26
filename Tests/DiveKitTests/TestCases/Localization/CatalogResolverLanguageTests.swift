import Foundation
import Testing
@testable import DiveKit
import DiveKitTestSupport

@Suite("Catalog resolver language", .tags(.localization))
struct CatalogResolverLanguageTests {
    /// German has no localization in the test catalog, so it keeps the
    /// language the test process runs in.
    @Test(arguments: [
        ("es_ES", "CADENA DE PRUEBA"),
        ("es_MX", "CADENA DE PRUEBA"),
        ("en_US", "TEST LOCALIZED STRING"),
        ("de_DE", "TEST LOCALIZED STRING")])
    func catalogResolverUsesLanguageOfLocale(identifier: String, expected: String) async {
        await given {
            Locale(identifier: identifier)
        } when: { locale in
            LocalizationResolver.catalog(in: .module).resolve("test.localization.key", [], locale)
        } then: { _, result in
            #expect(result == expected)
        }
    }

    @Test(arguments: [
        (1, "1,000 CADENA DE PRUEBA"),
        (2.5, "2,500 CADENAS DE PRUEBA")])
    func catalogResolverUsesPluralsOfLocale(quantity: Double, expected: String) async {
        await given {
            Locale(identifier: "es_ES")
        } when: { locale in
            LocalizationResolver.catalog(in: .module).resolve("test.localization.key.quantity", [quantity], locale)
        } then: { _, result in
            #expect(result == expected)
        }
    }

    /// The test catalog has Spanish, but not for this key.
    @Test func catalogResolverUsesAppLanguageForMissingTranslation() async {
        await given {
            Locale(identifier: "es_ES")
        } when: { locale in
            LocalizationResolver.catalog(in: .module).resolve("test.localization.key.english", [], locale)
        } then: { _, result in
            #expect(result == "TEST ENGLISH ONLY STRING")
        }
    }

    @Test func catalogResolverUsesAppLanguageForCurrentLocale() async {
        await given {
            String(localized: "test.localization.key", bundle: .module)
        } when: { _ in
            LocalizationResolver.catalog(in: .module).resolve("test.localization.key", [], .autoupdatingCurrent)
        } then: { expected, result in
            #expect(result == expected)
        }
    }
}
