import Foundation
@_spi(Experimental) import DiveKit

let configuration = Configuration(units: .metric, water: .salt)
let gasCalculator = GasCalculator(configuration: configuration)

let nitrox32 = try Blend.enrichedAir(0.32)
let profile = [
    try DiveSegment(start: Depth(0), end: Depth(30), duration: Minutes(2), blend: nitrox32),
    try DiveSegment(start: Depth(30), end: Depth(30), duration: Minutes(23), blend: nitrox32),
    try DiveSegment(start: Depth(30), end: Depth(5), duration: Minutes(3), blend: nitrox32),
    try DiveSegment(start: Depth(5), end: Depth(5), duration: Minutes(3), blend: nitrox32),
    try DiveSegment(start: Depth(5), end: Depth(0), duration: Minutes(1), blend: nitrox32)
]

let exposure = try gasCalculator.oxygenExposure(through: profile)

let units = exposure.result.toxicityUnits
    .formatted(.number.precision(.fractionLength(0)))
print("Pulmonary dose: \(units) OTU")

switch exposure.result.centralNervousSystem {
    case .fraction(let fraction):
        print("CNS: \(fraction.formatted(.percent.precision(.fractionLength(0))))")
    case .undefined(let segment):
        print("CNS: no limit for the segment starting at \(segment.start.value) m")
}
