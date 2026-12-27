import DiveKit

let nitrox32 = try Blend.enrichedAir(0.32)
let oxygenLimit = PartialPressure<Oxygen>(1.4)

let imperialCalculator = GasCalculator(
    configuration: Configuration(units: .imperial, water: .salt))
let imperialLimit = try imperialCalculator.maximumOperatingDepth(
    for: oxygenLimit,
    in: nitrox32)
