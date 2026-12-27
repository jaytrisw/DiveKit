import Foundation
@_spi(Experimental) import DiveKit

let gasCalculator = GasCalculator(
    configuration: Configuration(units: .imperial, water: .salt))
let oxygenStop = try DiveSegment(
    start: Depth(20),
    end: Depth(20),
    duration: Minutes(10),
    blend: try .enrichedAir(1))

func describe(_ exposure: OxygenExposure) -> String {
    switch exposure.centralNervousSystem {
        case .fraction(let fraction):
            return "CNS: \(fraction.formatted(.percent.precision(.fractionLength(0))))"
        case .undefined(let segment):
            let deepest = Depth(max(segment.start.value, segment.end.value))
            let depth = deepest.formatted(.depth(.feet, style: .short))
            return "CNS: no limit for the oxygen pressure at \(depth)"
    }
}

let exposure = try gasCalculator.oxygenExposure(through: [oxygenStop])
print(describe(exposure.result))

let baker = OxygenExposure.Model.baker
var extendedModel = baker
extendedModel.centralNervousSystem = { accumulated, oxygen, duration in
    baker.centralNervousSystem(accumulated, oxygen, duration)
        ?? (max(oxygen.from, oxygen.to) <= 1.61 ? accumulated + duration / 45 : nil)
}

let extendedExposure = try gasCalculator.oxygenExposure(
    through: [oxygenStop],
    using: extendedModel)
print(describe(extendedExposure.result))
