@_spi(Experimental) import DiveKit

struct ExposureWarning {
    let calculator: GasCalculator
    let model: OxygenExposure.Model

    func isNeeded(for profile: [DiveSegment]) throws -> Bool {
        let exposure = try calculator.oxygenExposure(through: profile, using: model)
        switch exposure.result.centralNervousSystem {
            case .fraction(let fraction):
                return fraction > 0.8
            case .undefined:
                return true
        }
    }
}
