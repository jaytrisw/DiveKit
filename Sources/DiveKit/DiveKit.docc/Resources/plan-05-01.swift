import DiveKit

func enrichedAir(oxygen: Double) -> Blend<Blended>? {
    do {
        return try Blend.enrichedAir(oxygen)
    } catch {
        print(error.localizedDescription)
        return nil
    }
}
