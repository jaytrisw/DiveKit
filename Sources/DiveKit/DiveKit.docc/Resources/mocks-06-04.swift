@_spi(Experimental) import DiveKit
@_spi(Experimental) import DiveKitMocks
import Testing
@testable import DiveApp

struct ExposureWarningTests {
    let mock = OxygenExposure.Model.Mock()

    @Test
    func warningIsNeededAboveEightyPercent() throws {
        given(mock)
            .toxicityUnits().willReturn(40)
            .centralNervousSystem().willReturn(0.9)

        let warning = ExposureWarning(
            calculator: GasCalculator(.metric, water: .salt),
            model: mock.model)
        let profile = [
            try DiveSegment(start: 30, end: 30, duration: 20, blend: .air)
        ]

        #expect(try warning.isNeeded(for: profile))

        verify(mock)
            .centralNervousSystem(duration: .value(20)).called(.once)
    }
}
