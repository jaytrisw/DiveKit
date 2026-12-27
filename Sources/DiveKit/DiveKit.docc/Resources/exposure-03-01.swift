import Foundation
@_spi(Experimental) import DiveKit

let gasCalculator = GasCalculator(
    configuration: Configuration(units: .imperial, water: .salt))
let oxygenStop = try DiveSegment(
    start: Depth(20),
    end: Depth(20),
    duration: Minutes(10),
    blend: try .enrichedAir(1))
