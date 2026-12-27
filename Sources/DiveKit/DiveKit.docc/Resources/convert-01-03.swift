import DiveKit

let configuration = Configuration(units: .metric, water: .salt)
let gasCalculator = GasCalculator(configuration: configuration)

let enteredDepth = Depth(100)
let plannedDepth = enteredDepth.converted(
    from: .feet,
    to: configuration.units.depth)
