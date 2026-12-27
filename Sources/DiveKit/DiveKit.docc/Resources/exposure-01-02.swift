import Foundation
@_spi(Experimental) import DiveKit

let configuration = Configuration(units: .metric, water: .salt)
let gasCalculator = GasCalculator(configuration: configuration)

let nitrox32 = try Blend.enrichedAir(0.32)
