import DiveKitTestSupport
import Testing
@_spi(Experimental) @testable import DiveKit

/// A call to a calculator method, and the call site its log entry should have.
struct LoggedCall: Sendable, CustomTestStringConvertible {
    struct Outcome: Equatable {
        /// Whether the call threw.
        let isFailure: Bool
        /// Whether the call had the same result or error with and without logging.
        let isUnchanged: Bool
    }

    let callSite: CallSite

    /// The inputs that the message should end with, or an empty string to skip the check.
    let inputs: String

    /// Performs the call with logging disabled and then with the recorder.
    let compare: @Sendable (LogRecorder) -> Outcome

    var testDescription: String { callSite.description }

    init<Value: Equatable & Sendable>(
        _ callSite: CallSite,
        inputs: String = "",
        _ calculate: @escaping @Sendable () throws -> Value) {
            self.callSite = callSite
            self.inputs = inputs
            compare = { recorder in
                let disabled = Self.outcome(of: calculate, in: .disabled)
                return .init(
                    isFailure: disabled.error != nil,
                    isUnchanged: disabled == Self.outcome(of: calculate, in: .enabled(recorder)))
            }
        }
}

private extension LoggedCall {
    struct Attempt<Value: Equatable>: Equatable {
        var value: Value?
        var error: DiveKit.Error?
    }

    static func outcome<Value: Equatable>(of calculate: () throws -> Value, in mode: Log.Mode) -> Attempt<Value> {
        do {
            return .init(value: try Log.standard.withMode(mode, operation: calculate))
        } catch {
            return .init(error: error as? DiveKit.Error)
        }
    }

    static let physics = PhysicsCalculator(.metric, water: .salt)
    static let gas = GasCalculator(.metric, water: .salt)
    static let buoyancy = BuoyancyCalculator(.metric, water: .salt)
    static let buhlmann = BuhlmannCalculator(.metric, water: .salt)

    /// Water that no depth or weight can be calculated in.
    static let invalidWater = Water(
        weight: { _ in .init(0, unit: .kilograms, per: .liters) },
        pressure: { .init(increase: .init(0, units: $0)) })

    static let tank = Tank(blend: .air, size: .init(volume: 12, ratedPressure: 200, unit: .liters))

    static func unblended(oxygen: Double) throws -> Blend<Unblended> {
        try Blend<Unblended>().adding(.oxygen, pressure: oxygen).adding(.nitrogen, pressure: 0.79)
    }

    static func profile() throws -> [DiveSegment] {
        [
            try .init(start: 0, end: 40, duration: 2, blend: .air),
            try .init(start: 40, end: 40, duration: 30, blend: .air)
        ]
    }

    static let air = "Nitrogen 0.79 Oxygen 0.21"
    static let profileText = "[0.0 to 40.0 in 2.0 min on \(air), 40.0 to 40.0 in 30.0 min on \(air)]"
    static let tissuesText = "16 compartments of zhl16c"

    /// Tissues after the profile, without the entries of the calls that load them.
    static func tissues() throws -> BuhlmannCalculator.Tissues {
        try Log.standard.withMode(.disabled) {
            try buhlmann.loaded(try buhlmann.surfaceTissues(), through: try profile())
        }
    }

    /// A calculator with a water vapor pressure that no tissue can be loaded with.
    static func invalidBuhlmann() -> BuhlmannCalculator {
        var settings = BuhlmannCalculator.Settings.defaults(for: .metric)
        settings.waterVapor = -1
        return .init(configuration: .init(units: .metric, water: .salt), settings: settings)
    }
}

extension LoggedCall {
    /// A call to each method that returns a result.
    static let successes: [LoggedCall] = [
        .init("PhysicsCalculator.gaugePressure(at:)", inputs: "for [30.0]") {
            try physics.gaugePressure(at: 30)
        },
        .init("PhysicsCalculator.airVolumeFromSurface(to:with:)", inputs: "for [30.0, 10.0]") {
            try physics.airVolumeFromSurface(to: 30, with: 10)
        },
        .init("PhysicsCalculator.airVolumeToSurface(from:with:)", inputs: "for [30.0, 10.0]") {
            try physics.airVolumeToSurface(from: 30, with: 10)
        },
        .init("PhysicsCalculator.atmospheresAbsolute(at:)", inputs: "for [30.0]") {
            try physics.atmospheresAbsolute(at: 30)
        },
        .init("PhysicsCalculator.pressureChange(from:to:)", inputs: "for [10.0, 30.0]") {
            try physics.pressureChange(from: 10, to: 30)
        },
        .init("GasCalculator.partialPressure(of:at:)", inputs: "for [Oxygen 0.21, 30.0]") {
            try gas.partialPressure(of: Blend.air.fractionalPressure(of: .oxygen), at: 30)
        },
        .init("GasCalculator.bestBlend(for:partialPressure:)", inputs: "for [30.0, 1.4 atm]") {
            try gas.bestBlend(for: 30, partialPressure: 1.4)
        },
        .init("GasCalculator.equivalentAirDepth(for:with:)", inputs: "for [30.0, Nitrogen 0.5 Oxygen 0.5]") {
            try gas.equivalentAirDepth(for: 30, with: .enrichedAir(0.5))
        },
        .init("GasCalculator.maximumOperatingDepth(for:in:)", inputs: "for [1.4 atm, \(air)]") {
            try gas.maximumOperatingDepth(for: 1.4, in: .air)
        },
        .init("GasCalculator.partialPressure(of:in:at:)", inputs: "for [Oxygen, \(air), 30.0]") {
            try gas.partialPressure(of: Oxygen(), in: .air, at: 30)
        },
        .init("GasCalculator.surfaceAirConsumption(at:for:start:end:)", inputs: "for [30.0, 10.0, 200.0, 150.0]") {
            try gas.surfaceAirConsumption(at: 30, for: 10, start: 200, end: 150)
        },
        .init("GasCalculator.respiratoryMinuteVolume(at:for:consuming:with:)", inputs: "for [30.0, 10.0, 50.0, 12.0 liters rated at 200.0 of \(air)]") {
            try gas.respiratoryMinuteVolume(at: 30, for: 10, consuming: 50, with: tank)
        },
        .init("GasCalculator.equivalentNarcoticDepth(for:with:treating:)", inputs: "for [30.0, \(air), [Oxygen potency 1.0]]") {
            try gas.equivalentNarcoticDepth(for: 30, with: .air, treating: .narcotic(Oxygen()))
        },
        .init("GasCalculator.equivalentNarcoticDepth(for:with:treating:)", inputs: "for [30.0, \(air), [Oxygen potency 1.0]]") {
            try gas.equivalentNarcoticDepth(for: 30, with: try unblended(oxygen: 0.21), treating: .narcotic(Oxygen()))
        },
        .init("GasCalculator.oxygenExposure(through:using:)", inputs: "for [\(profileText), model]") {
            try gas.oxygenExposure(through: try profile())
        },
        .init("GasCalculator.partialPressure(of:in:at:)", inputs: "for [Oxygen, \(air), 30.0]") {
            try gas.partialPressure(of: Oxygen(), blending: try unblended(oxygen: 0.21), at: 30)
        },
        .init("GasCalculator.surfaceAirConsumption(at:for:consuming:)", inputs: "for [30.0, 10.0, 50.0]") {
            try gas.surfaceAirConsumption(at: 30, for: 10, consuming: 50)
        },
        .init("GasCalculator.equivalentAirDepth(for:with:)", inputs: "for [30.0, \(air)]") {
            try gas.equivalentAirDepth(for: 30, with: try unblended(oxygen: 0.21))
        },
        .init("BuoyancyCalculator.buoyancy(of:)", inputs: "for [weight 10.0 and volume 12.0]") {
            try buoyancy.buoyancy(of: .init(weight: 10, volume: 12))
        },
        .init("BuoyancyCalculator.buoyancyOfObject(weighing:andDisplacing:)", inputs: "for [10.0, 12.0]") {
            try buoyancy.buoyancyOfObject(weighing: 10, andDisplacing: 12)
        },
        .init("BuoyancyCalculator.volumeOfObject(weighing:with:)", inputs: "for [10.0, neutral]") {
            try buoyancy.volumeOfObject(weighing: 10, with: .neutral)
        },
        .init("BuhlmannCalculator.surfaceTissues()", inputs: "for []") {
            try buhlmann.surfaceTissues()
        },
        .init("BuhlmannCalculator.loaded(_:through:)", inputs: "for [\(tissuesText), \(profileText)]") {
            try buhlmann.loaded(try tissues(), through: try profile())
        },
        .init("BuhlmannCalculator.ceiling(of:)", inputs: "for [\(tissuesText)]") {
            try buhlmann.ceiling(of: try tissues())
        },
        .init("BuhlmannCalculator.noDecompressionLimit(of:at:breathing:)", inputs: "for [\(tissuesText), 20.0, \(air)]") {
            try buhlmann.noDecompressionLimit(of: try tissues(), at: 20, breathing: .air)
        },
        .init("BuhlmannCalculator.schedule(of:from:breathing:switchingTo:)", inputs: "for [\(tissuesText), 40.0, \(air), [Nitrogen 0.5 Oxygen 0.5]]") {
            try buhlmann.schedule(of: try tissues(), from: 40, breathing: .air, switchingTo: [try .enrichedAir(0.5)])
        }
    ]

    /// A call to each method that throws an error.
    static let failures: [LoggedCall] = [
        .init("PhysicsCalculator.gaugePressure(at:)") { try physics.gaugePressure(at: -1) },
        .init("PhysicsCalculator.airVolumeFromSurface(to:with:)") { try physics.airVolumeFromSurface(to: 30, with: -10) },
        .init("PhysicsCalculator.airVolumeToSurface(from:with:)") { try physics.airVolumeToSurface(from: -30, with: 10) },
        .init("PhysicsCalculator.atmospheresAbsolute(at:)") { try physics.atmospheresAbsolute(at: -1) },
        .init("PhysicsCalculator.pressureChange(from:to:)") { try physics.pressureChange(from: 10, to: -30) },
        .init("GasCalculator.partialPressure(of:at:)") {
            try gas.partialPressure(of: Blend.air.fractionalPressure(of: .oxygen), at: -1)
        },
        .init("GasCalculator.bestBlend(for:partialPressure:)") { try gas.bestBlend(for: 30, partialPressure: 0) },
        .init("GasCalculator.equivalentAirDepth(for:with:)") { try gas.equivalentAirDepth(for: -1, with: .air) },
        .init("GasCalculator.maximumOperatingDepth(for:in:)") { try gas.maximumOperatingDepth(for: 0, in: .air) },
        .init("GasCalculator.partialPressure(of:in:at:)") { try gas.partialPressure(of: Oxygen(), in: .air, at: -1) },
        .init("GasCalculator.surfaceAirConsumption(at:for:start:end:)") {
            try gas.surfaceAirConsumption(at: 30, for: 10, start: 150, end: 200)
        },
        .init("GasCalculator.respiratoryMinuteVolume(at:for:consuming:with:)") {
            try gas.respiratoryMinuteVolume(at: 30, for: -10, consuming: 50, with: tank)
        },
        .init("GasCalculator.equivalentNarcoticDepth(for:with:treating:)") { try gas.equivalentNarcoticDepth(for: -1, with: .air) },
        .init("GasCalculator.equivalentNarcoticDepth(for:with:treating:)") {
            try gas.equivalentNarcoticDepth(for: 30, with: try unblended(oxygen: 0.2))
        },
        .init("GasCalculator.oxygenExposure(through:using:)") {
            try GasCalculator(.metric, water: invalidWater).oxygenExposure(through: try profile())
        },
        .init("GasCalculator.partialPressure(of:blending:at:)") {
            try gas.partialPressure(of: Oxygen(), blending: try unblended(oxygen: 0.2), at: 30)
        },
        .init("GasCalculator.surfaceAirConsumption(at:for:consuming:)") {
            try gas.surfaceAirConsumption(at: -30, for: 10, consuming: 50)
        },
        .init("GasCalculator.equivalentAirDepth(for:with:)") {
            try gas.equivalentAirDepth(for: 30, with: try unblended(oxygen: 0.2))
        },
        .init("BuoyancyCalculator.buoyancy(of:)") { try buoyancy.buoyancy(of: .init(weight: -10, volume: 12)) },
        .init("BuoyancyCalculator.buoyancyOfObject(weighing:andDisplacing:)") {
            try buoyancy.buoyancyOfObject(weighing: 10, andDisplacing: -12)
        },
        .init("BuoyancyCalculator.volumeOfObject(weighing:with:)") {
            try BuoyancyCalculator(.metric, water: invalidWater).volumeOfObject(weighing: 10, with: .neutral)
        },
        .init("BuhlmannCalculator.surfaceTissues()") { try invalidBuhlmann().surfaceTissues() },
        .init("BuhlmannCalculator.loaded(_:through:)") { try invalidBuhlmann().loaded(try tissues(), through: try profile()) },
        .init("BuhlmannCalculator.ceiling(of:)") {
            try BuhlmannCalculator(.metric, water: invalidWater).ceiling(of: try tissues())
        },
        .init("BuhlmannCalculator.noDecompressionLimit(of:at:breathing:)") {
            try buhlmann.noDecompressionLimit(of: try tissues(), at: -20, breathing: .air)
        },
        .init("BuhlmannCalculator.schedule(of:from:breathing:switchingTo:)") {
            try buhlmann.schedule(of: try tissues(), from: -40, breathing: .air, switchingTo: [])
        }
    ]
}
