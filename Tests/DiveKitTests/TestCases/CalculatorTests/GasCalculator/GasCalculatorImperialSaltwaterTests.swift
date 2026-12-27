import Testing
@testable import DiveKit
import DiveKitTestSupport

@Suite("Gas calculator, imperial salt water", .tags(.gasCalculator, .saltWater, .imperial))
final class GasCalculatorImperialSaltwaterTests {

    let sut: GasCalculator

    init() {
        sut = .init(.imperial, water: .salt)
    }
}
