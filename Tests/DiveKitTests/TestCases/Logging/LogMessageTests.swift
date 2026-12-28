import DiveKitTestSupport
import Foundation
import Testing
@_spi(Experimental) @testable import DiveKit

@Suite("Log messages", .tags(.logging))
struct LogMessageTests {
    private static let setup = "metric, 10.0 meters per atm, 1.025 kilograms per liters"

    @Test func resultComesBeforeTheInputs() async throws {
        try await given {
            PhysicsCalculator(.metric, water: .salt)
        } when: { calculator in
            try Self.message { try calculator.airVolumeToSurface(from: 30, with: 10) }
        } then: { _, message in
            #expect(message == "\(Self.setup): returned 40.0 liters for [30.0, 10.0]")
        }
    }

    @Test func errorComesBeforeTheInputs() async throws {
        try await given {
            PhysicsCalculator(.metric, water: .salt)
        } when: { calculator in
            try Self.message { try calculator.airVolumeToSurface(from: -1, with: 10) }
        } then: { _, message in
            #expect(message == "\(Self.setup): threw negative depth -1.0 for [-1.0, 10.0]")
        }
    }

    @Test func invalidBlendIsDescribedOnce() async throws {
        try await given {
            try Blend<Unblended>().adding(.oxygen, pressure: 0.5)
        } when: { blend in
            try Self.message { try GasCalculator(.metric, water: .salt).equivalentAirDepth(for: 30, with: blend) }
        } then: { _, message in
            #expect(message == "\(Self.setup): threw invalid blend, total pressure 0.5 in Oxygen 0.5 for [30.0, Oxygen 0.5]")
        }
    }

    @Test func decompressionMessageHasTheSettings() async throws {
        try await given {
            var settings = BuhlmannCalculator.Settings.defaults(for: .metric)
            settings.gradientFactors = try GradientFactors(low: try GradientFactor(0.3), high: try GradientFactor(0.85))
            settings.ascent = try AscentProfile(rate: 10, stopInterval: 3, lastStop: 6)
            settings.waterVapor = 0.05
            settings.switchPartialPressure = 1.5
            return BuhlmannCalculator(configuration: .init(units: .metric, water: .salt), settings: settings)
        } when: { calculator in
            let tissues = try calculator.surfaceTissues()
            return try Self.message { try calculator.ceiling(of: tissues) }
        } then: { _, message in
            #expect(message == Self.setup
                + ", zhl16c, gradient factors 0.3 and 0.85, ascent at 10.0 per minute, stops every 3.0, last stop at 6.0"
                + ", water vapor 0.05 atm, switches at 1.5 atm: returned 0.0 meters for [16 compartments of zhl16c]")
        }
    }

    @Test func messageDoesNotUseTheLocale() async throws {
        try await given {
            Locale(identifier: "de_DE")
        } when: { locale in
            try Localization.standard.withLocale(locale) {
                try Self.message { try PhysicsCalculator(.metric, water: .salt).atmospheresAbsolute(at: 12.5) }
            }
        } then: { _, message in
            #expect(message == "\(Self.setup): returned 2.25 atmospheres for [12.5]")
        }
    }

    /// OSLog cuts a line at about 1,024 bytes.
    @Test func resultOfALongProfileIsNearTheStart() async throws {
        try await given {
            try (0..<100).map { _ in try DiveSegment(start: 30, end: 30, duration: 1, blend: .air) }
        } when: { profile in
            let calculator = BuhlmannCalculator(.metric, water: .salt)
            let tissues = try calculator.surfaceTissues()
            return try Self.message { try calculator.loaded(tissues, through: profile) }
        } then: { _, message in
            #expect(message.utf8.count > 1_024)
            #expect(message.prefix(1_024).contains(": returned 16 compartments of zhl16c for ["))
        }
    }

    // MARK: - Context

    @Test func messageChangesWithTheWater() async throws {
        try await given {
            [
                Water.salt,
                Water(weight: Water.salt.weight, pressure: { .init(increase: .init(9.9, units: $0)) }),
                Water(weight: { _ in .init(1.03, unit: .kilograms, per: .liters) }, pressure: Water.salt.pressure)
            ]
        } when: { waters in
            try waters.map { water in
                try Self.message { try PhysicsCalculator(.metric, water: water).atmospheresAbsolute(at: 0) }
            }
        } then: { waters, messages in
            #expect(Set(messages).count == waters.count)
        }
    }

    @Test func messageChangesWithTheGradientFactors() async throws {
        try await given {
            var settings = BuhlmannCalculator.Settings.defaults(for: .metric)
            settings.gradientFactors = try GradientFactors(low: try GradientFactor(0.99), high: .full)
            return [settings, .defaults(for: .metric)]
        } when: { (settings: [BuhlmannCalculator.Settings]) in
            try settings.map { settings in
                let calculator = BuhlmannCalculator(configuration: .init(units: .metric, water: .salt), settings: settings)
                let tissues = try calculator.surfaceTissues()
                return try Self.message { try calculator.ceiling(of: tissues) }
            }
        } then: { _, messages in
            #expect(messages[0] != messages[1])
        }
    }

    @Test func messageHasTheTableOfTheTissues() async throws {
        try await given {
            var settings = BuhlmannCalculator.Settings.defaults(for: .metric)
            settings.table = Buhlmann.Table(Array(Buhlmann.Table.zhl16c.rows.prefix(2)))
            return BuhlmannCalculator(configuration: .init(units: .metric, water: .salt), settings: settings)
        } when: { customCalculator in
            let tissues = try customCalculator.surfaceTissues()
            return try Self.message { try BuhlmannCalculator(.metric, water: .salt).ceiling(of: tissues) }
        } then: { _, message in
            #expect(message.contains(", zhl16c, "))
            #expect(message.hasSuffix("for [2 compartments of custom table of 2 rows]"))
        }
    }
}

private extension LogMessageTests {
    /// The message of the only entry that `calculate` logs, whether it throws or not.
    static func message<Value>(of calculate: () throws -> Value) throws -> String {
        let recorder = LogRecorder()
        _ = try? Log.standard.withMode(.enabled(recorder), operation: calculate)
        #expect(recorder.entries.count == 1)
        return try #require(recorder.entries.first).message
    }
}
