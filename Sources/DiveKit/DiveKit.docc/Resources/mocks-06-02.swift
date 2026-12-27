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
    }
}
