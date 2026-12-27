import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Blend Unblended", .tags(.blend))
struct BlendUnblendedTests {
    @Test
    func addWithValidInput() throws {
        var sut = Blend<Unblended>()
        let oxygenFraction = 0.8
        let fractionalPressure = try FractionalPressure(of: .oxygen, fractionalPressure: oxygenFraction)

        try sut.add(fractionalPressure)

        #expect(sut.components().count == 1)
        #expect(sut.fractionalPressure(of: .oxygen) == oxygenFraction)
    }

    @Test(.tags(.error), arguments: [-0.8, 1.01])
    func addWithInvalidInput_consumingUnsafeAPI(oxygenFraction: Double) throws {
        var sut = Blend<Unblended>()
        let fractionalPressure = FractionalPressure(.oxygen, fractionalPressure: oxygenFraction)
        let expectedError = Error.blend(.pressureRange(oxygenFraction, sut), "Blend<Unblended>.add(_:)")

        try expectThrowsError(
            when: sut.add(fractionalPressure),
            then: expectedError) {
                #expect($0.localizationValue == "dive.kit.error.blend.pressure.range")
            }
    }

    @Test
    func addingWithValidInput() throws {
        let sut = Blend<Unblended>()
        let oxygenFraction = 0.8
        let fractionalPressure = try FractionalPressure(of: .oxygen, fractionalPressure: oxygenFraction)

        let result = try sut.adding(fractionalPressure)

        #expect(result.components().count == 1)
        #expect(result.fractionalPressure(of: .oxygen) == oxygenFraction)
    }

    @Test
    func updateWithValidInput() throws {
        var sut = Blend<Unblended>()
        let initialOxygenFraction = 0.8
        let updatedOxygenFraction = 0.4
        try sut.add(.oxygen, pressure: initialOxygenFraction)

        try sut.update(.oxygen, pressure: updatedOxygenFraction)

        #expect(sut.components().count == 1)
        #expect(sut.fractionalPressure(of: .oxygen) == updatedOxygenFraction)
    }

    @Test
    func updateWithFractionalPressure() throws {
        var sut = Blend<Unblended>()
        let initialOxygenFraction = 0.8
        let updatedOxygenFraction = 0.4
        let fractionalPressure = try FractionalPressure(of: .oxygen, fractionalPressure: updatedOxygenFraction)
        try sut.add(.oxygen, pressure: initialOxygenFraction)

        try sut.update(fractionalPressure)

        #expect(sut.components().count == 1)
        #expect(sut.fractionalPressure(of: .oxygen) == updatedOxygenFraction)
    }

    @Test(.tags(.error))
    func updateWithInvalidInput() throws {
        var sut = Blend<Unblended>()
        let oxygenFraction = 1.01
        let expectedError = Error.blend(.pressureRange(oxygenFraction, sut), "Blend<Unblended>.update(_:pressure:)")

        try expectThrowsError(
            when: sut.update(.oxygen, pressure: oxygenFraction),
            then: expectedError) {
                #expect($0.localizationValue == "dive.kit.error.blend.pressure.range")
            }
    }

    @Test
    func updatingWithValidInput() throws {
        var sut = Blend<Unblended>()
        let initialOxygenFraction = 0.8
        let updatedOxygenFraction = 0.4
        try sut.add(.oxygen, pressure: initialOxygenFraction)

        let result = try sut.updating(.oxygen, pressure: updatedOxygenFraction)

        #expect(sut.fractionalPressure(of: .oxygen) == initialOxygenFraction)
        #expect(result.components().count == 1)
        #expect(result.fractionalPressure(of: .oxygen) == updatedOxygenFraction)
    }

    @Test
    func updatingWithFractionalPressure() throws {
        var sut = Blend<Unblended>()
        let initialOxygenFraction = 0.8
        let updatedOxygenFraction = 0.4
        let fractionalPressure = try FractionalPressure(of: .oxygen, fractionalPressure: updatedOxygenFraction)
        try sut.add(.oxygen, pressure: initialOxygenFraction)

        let result = try sut.updating(fractionalPressure)

        #expect(sut.fractionalPressure(of: .oxygen) == initialOxygenFraction)
        #expect(result.components().count == 1)
        #expect(result.fractionalPressure(of: .oxygen) == updatedOxygenFraction)
    }

    @Test
    func fillWithValidInput() throws {
        var sut = Blend<Unblended>()

        try sut.fill(with: Oxygen())

        #expect(sut.components().count == 1)
        #expect(sut.fractionalPressure(of: .oxygen) == 1)
    }

    @Test
    func fillingWithValidInput() throws {
        let sut = Blend<Unblended>()

        let result = try sut.filling(with: Oxygen())

        #expect(result.components().count == 1)
        #expect(result.fractionalPressure(of: .oxygen) == 1)
        #expect(result.components().first.forceUnwrap().isEqual(to: .oxygen))
    }

    @Test
    func blendWithValidInput() throws {
        var sut = Blend<Unblended>()
        try sut.fill(with: Oxygen())

        let result = try sut.blend()

        #expect(result.components().count == 1)
        #expect(try result.fractionalPressure(of: .oxygen).value == 1)
    }

    @Test(.tags(.error))
    func blendWithInvalidInput() throws {
        var sut = Blend<Unblended>()
        let oxygenFraction = 0.1
        try sut.add(.oxygen, pressure: oxygenFraction)
        let expectedError = Error.blend(.totalPressure(oxygenFraction, sut), "Blend<Unblended>.blend()")

        try expectThrowsError(
            when: sut.blend(),
            then: expectedError) {
                #expect($0.localizationValue == "dive.kit.error.blend.total.pressure")
            }
    }

    @Test
    func initializeWithFractionalPressures() throws {
        let oxygen = try FractionalPressure(of: .oxygen, fractionalPressure: 0.40)
        let nitrogen = try FractionalPressure(of: .nitrogen, fractionalPressure: 0.60)
        let sut = try Blend<Unblended>(oxygen, nitrogen)

        let result = try sut.blend()

        #expect(try result.fractionalPressure(of: .oxygen) == oxygen)
        #expect(try result.fractionalPressure(of: .nitrogen) == nitrogen)
        #expect(result.totalPressure == 1.0)
        #expect(result.components().count == 2)
    }

    @Test(.tags(.error))
    func initializeWithFractionalPressuresRejectsDuplicateGas() async throws {
        try await given {
            let first = try FractionalPressure(of: .oxygen, fractionalPressure: 0.20)
            let nitrogen = try FractionalPressure(of: .nitrogen, fractionalPressure: 0.68)
            let second = try FractionalPressure(of: .oxygen, fractionalPressure: 0.32)
            return (first: first, nitrogen: nitrogen, second: second)
        } when: { input in
            Result { try Blend<Unblended>(input.first, input.nitrogen, input.second) }
        } then: { input, result in
            let blend = try Blend<Unblended>(input.first, input.nitrogen)
            try expectThrowsError(
                when: result.get(),
                then: .blend(.gasAlreadyPresent(Oxygen(), blend), "Blend<Unblended>.init(_:)")) {
                    #expect($0.localizationValue == "dive.kit.error.blend.gas.already.present")
                }
        }
    }

    @Test
    func initializeWithResultBuilder() throws {
        let sut = try Blend<Unblended> { () throws(DiveKit.Error) in
            try FractionalPressure(of: .oxygen, fractionalPressure: 0.40)

            try FractionalPressure(of: .nitrogen, fractionalPressure: 0.60)
        }

        #expect(sut.totalPressure == 1.0)
        #expect(sut.components().count == 2)
    }

    @Test
    func initializeWithResultBuilder_consumingUnsafeAPI() {
        let oxygen = FractionalPressure(.oxygen, fractionalPressure: 0.40)
        let nitrogen = FractionalPressure(.nitrogen, fractionalPressure: 0.60)

        let sut = Blend<Unblended> {
            oxygen

            nitrogen
        }

        #expect(sut.totalPressure == 1.0)
        #expect(sut.components().count == 2)
    }

    static let wholePercentTrimixes: [(Int, Int)] = (1...100).flatMap { oxygen in
        (0...(100 - oxygen)).map { helium in (oxygen, helium) }
    }

    // One test that loops, not 5,050 parameterized cases: under xcodebuild each
    // case is a reported event, and that many stalls the test run on CI.
    @Test
    func blendAcceptsEveryWholePercentTrimix() async {
        await given {
            Self.wholePercentTrimixes
        } when: { mixes in
            mixes.map { oxygen, helium in
                Result {
                    try Blend<Unblended>()
                        .adding(.oxygen, pressure: Double(oxygen) / 100)
                        .adding(.helium, pressure: Double(helium) / 100)
                        .filling(with: Nitrogen())
                        .blend()
                        .totalPressure
                }
            }
        } then: { mixes, totalPressures in
            for ((oxygen, helium), totalPressure) in zip(mixes, totalPressures) {
                switch totalPressure {
                    case let .success(totalPressure):
                        #expect(totalPressure.isApproximately(1), "Tx \(oxygen)/\(helium)")
                    case let .failure(error):
                        Issue.record(error, "Tx \(oxygen)/\(helium)")
                }
            }
        }
    }

    @Test(arguments: [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]])
    func totalPressureIgnoresInsertionOrder(order: [Int]) async throws {
        // Tx 18/35 sums to 0.9999999999999999 in two of the six orders, so an
        // order-dependent sum shows up as an exact mismatch.
        let additions: [(inout Blend<Unblended>) throws -> Void] = [
            { try $0.add(.oxygen, pressure: 0.18) },
            { try $0.add(.helium, pressure: 0.35) },
            { try $0.add(.nitrogen, pressure: 0.47) }]
        func build(_ order: [Int]) throws -> Blend<Unblended> {
            var blend = Blend<Unblended>()
            for index in order {
                try additions[index](&blend)
            }
            return blend
        }

        try await given {
            (reference: try build([0, 1, 2]), blend: try build(order))
        } when: { input in
            input.blend.totalPressure
        } then: { input, totalPressure in
            #expect(totalPressure == input.reference.totalPressure)
            #expect(throws: Never.self) { try input.blend.blend() }
        }
    }

    enum Fill: CaseIterable, Sendable {
        case fill
        case filling

        var callSite: CallSite {
            switch self {
                case .fill: "Blend<Unblended>.fill(with:)"
                case .filling: "Blend<Unblended>.filling(with:)"
            }
        }

        @discardableResult
        func run(on blend: Blend<Unblended>) throws -> Blend<Unblended> {
            var blend = blend
            switch self {
                case .fill: try blend.fill(with: Nitrogen())
                case .filling: blend = try blend.filling(with: Nitrogen())
            }
            return blend
        }
    }

    @Test(arguments: Fill.allCases)
    func fillReplacesFractionOfGasAlreadyPresent(fill: Fill) throws {
        let blend = try Blend<Unblended>()
            .adding(.oxygen, pressure: 0.25)
            .adding(.nitrogen, pressure: 0.5)

        let result = try fill.run(on: blend)

        #expect(result.fractionalPressure(of: .oxygen) == 0.25)
        #expect(result.fractionalPressure(of: .nitrogen) == 0.75)
        #expect(throws: Never.self) { try result.blend() }
    }

    @Test(.tags(.error), arguments: Fill.allCases)
    func fillRejectsOverfullBlend(fill: Fill) async throws {
        try await given {
            let blend = try Blend<Unblended>()
                .adding(.oxygen, pressure: 0.8)
                .adding(.helium, pressure: 0.8)
            let expectedError = Error.blend(.pressureRange(1 - blend.totalPressure, blend), fill.callSite)
            return (blend: blend, expectedError: expectedError)
        } when: { input in
            try expectThrowsError(
                when: try fill.run(on: input.blend),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.blend.pressure.range")
                }
        }
    }
}
