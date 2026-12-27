import DiveKit

let configuration = Configuration(units: .metric, water: .salt)
let gasCalculator = GasCalculator(configuration: configuration)

let enteredDepth = Depth(100)
let plannedDepth = enteredDepth.converted(
    from: .feet,
    to: configuration.units.depth)

let nitrox32 = try Blend.enrichedAir(0.32)
let maximumOperatingDepth = try gasCalculator.maximumOperatingDepth(
    for: PartialPressure<Oxygen>(1.4),
    in: nitrox32)

if plannedDepth.value > maximumOperatingDepth.result.value {
    print("Nitrox 32 is too rich for the planned depth.")
}

let displayedLimit = maximumOperatingDepth.result.converted(to: .feet)
let formattedLimit = Depth(displayedLimit.value.rounded(.down))
    .formatted(.depth(displayedLimit.unit, style: .short))

print("Maximum depth on nitrox 32: \(formattedLimit)")

let aluminum80 = Tank(
    blend: nitrox32,
    size: Tank.Size(volume: Volume(77.4), ratedPressure: Pressure(3_000), unit: .cubicFeet))
