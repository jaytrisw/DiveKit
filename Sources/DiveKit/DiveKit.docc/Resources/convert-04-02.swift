import DiveKit

let nitrox32 = try Blend.enrichedAir(0.32)
let oxygenLimit = PartialPressure<Oxygen>(1.4)

let imperialCalculator = GasCalculator(
    configuration: Configuration(units: .imperial, water: .salt))
let imperialLimit = try imperialCalculator.maximumOperatingDepth(
    for: oxygenLimit,
    in: nitrox32)

let metricCalculator = GasCalculator(
    configuration: Configuration(units: .metric, water: .salt))
let convertedLimit = imperialLimit.result.converted(to: .meters)
let oxygenAtConvertedLimit = try metricCalculator.partialPressure(
    of: Oxygen(),
    in: nitrox32,
    at: Depth(convertedLimit.value))
