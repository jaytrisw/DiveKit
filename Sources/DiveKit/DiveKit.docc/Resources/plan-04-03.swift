import DiveKit

let configuration = Configuration(units: .metric, water: .salt)
let physicsCalculator = PhysicsCalculator(configuration: configuration)
let gasCalculator = GasCalculator(configuration: configuration)

let plannedDepth = Depth(30)
let plannedTime = Minutes(25)

let nitrox32 = try Blend.enrichedAir(0.32)
let maximumOperatingDepth = try gasCalculator.maximumOperatingDepth(
    for: PartialPressure<Oxygen>(1.4),
    in: nitrox32)

if plannedDepth.value > maximumOperatingDepth.result.value {
    print("Nitrox 32 is too rich for the planned depth.")
}

let oxygenAtPlannedDepth = try gasCalculator.partialPressure(
    of: Oxygen(),
    in: nitrox32,
    at: plannedDepth,
    using: physicsCalculator)
let equivalentAirDepth = try gasCalculator.equivalentAirDepth(
    for: plannedDepth,
    with: nitrox32)

let surfaceAirConsumption = try gasCalculator.surfaceAirConsumption(
    at: Depth(18),
    for: Minutes(45),
    start: Pressure(200),
    end: Pressure(60),
    using: physicsCalculator)

let steel12 = Tank(
    blend: nitrox32,
    size: Tank.Size(volume: Volume(12), ratedPressure: Pressure(232), unit: .liters))
let respiratoryMinuteVolume = try gasCalculator.respiratoryMinuteVolume(
    at: Depth(18),
    for: Minutes(45),
    consuming: Pressure(140),
    with: steel12,
    using: physicsCalculator)

let ambientPressure = try physicsCalculator.atmospheresAbsolute(at: plannedDepth)
let gasNeeded = respiratoryMinuteVolume.result.value
    * ambientPressure.result.value
    * plannedTime.value

let fillPressure = Pressure(200)
let usableGas = steel12.size.volume.value * fillPressure.value * 2 / 3

if gasNeeded > usableGas {
    print("The plan needs more gas than the tank holds, less a reserve.")
}

let formattedMaximumOperatingDepth = Depth(maximumOperatingDepth.result.value)
    .formatted(.depth(maximumOperatingDepth.result.unit, style: .short))
let formattedRespiratoryMinuteVolume = Rate<Volume>(respiratoryMinuteVolume.result.value)
    .formatted(
        .rate(respiratoryMinuteVolume.result.unit, style: .short)
            .precision(.fractionLength(1)))
let formattedGasNeeded = Volume(gasNeeded)
    .formatted(
        .volume(configuration.units.volume, style: .short)
            .precision(.fractionLength(0)))

print("Maximum depth on nitrox 32: \(formattedMaximumOperatingDepth)")
print("Breathing rate: \(formattedRespiratoryMinuteVolume)")
print("Gas needed: \(formattedGasNeeded)")
