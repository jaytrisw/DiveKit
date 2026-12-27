import DiveKit

enum GasCheck: Equatable {
    case suitable
    case tooDeep
    case failed(DiveKit.Error)
}

struct DivePlanner {
    let calculator: any GasCalculating

    func check(_ blend: Blend<Blended>, at depth: Depth) -> GasCheck {
        do {
            let limit = try calculator.maximumOperatingDepth(for: 1.4, in: blend)
            return depth.value <= limit.result.value ? .suitable : .tooDeep
        } catch {
            return .failed(error)
        }
    }
}
