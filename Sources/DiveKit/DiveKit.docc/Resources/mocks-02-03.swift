import DiveKit
import DiveKitMocks
import Testing
@testable import DiveApp

struct DivePlannerTests {
    let mock = GasCalculatorMock(.metric, water: .salt)

    @Test
    func gasIsTooDeepBelowItsLimit() {
        given(mock)
            .maximumOperatingDepth(for: .any, in: .any)
            .willReturn(.mock(30, unit: .meters, configuration: mock.configuration))

        let planner = DivePlanner(calculator: mock)

        #expect(planner.check(.air, at: 30) == .suitable)
        #expect(planner.check(.air, at: 31) == .tooDeep)
    }
}
