import DiveKit

func enrichedAir(oxygen: Double) -> Blend<Blended>? {
    do {
        return try Blend.enrichedAir(oxygen)
    } catch {
        switch error {
            case .range(.upperBound(let provided, _), _) where provided > 1:
                print("Enter the oxygen fraction as a decimal, such as 0.32 for 32%.")
            default:
                print(error.localizedDescription)
        }
        return nil
    }
}

let enteredBlend = enrichedAir(oxygen: 32)
