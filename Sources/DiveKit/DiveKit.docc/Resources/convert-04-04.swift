import DiveKit

let nitrox32 = try Blend.enrichedAir(0.32)
let oxygenLimit = PartialPressure<Oxygen>(1.4)

let configuration = Configuration(units: .metric, water: .salt)
let gasCalculator = GasCalculator(configuration: configuration)

func isWithinLimit(_ depth: Depth, in unit: Depth.Unit) throws -> Bool {
    let limit = try gasCalculator.maximumOperatingDepth(for: oxygenLimit, in: nitrox32)
    return depth.converted(from: unit, to: limit.result.unit).value <= limit.result.value
}

print(try isWithinLimit(Depth(110), in: .feet))
print(try isWithinLimit(Depth(111), in: .feet))
