import Testing
@_spi(Experimental) @testable import DiveKit
import DiveKitTestSupport

@Suite("Blend Unblended", .tags(.blend))
struct BlendUnblendedTests {
    @Test
    func updatingWithValidInput() async throws {
        try await given {
            try Blend<Unblended>().adding(.oxygen, pressure: 0.8)
        } when: { blend in
            try blend.updating(.oxygen, pressure: 0.4)
        } then: { blend, result in
            #expect(blend.fractionalPressure(of: .oxygen) == 0.8)
            #expect(result.components().count == 1)
            #expect(result.fractionalPressure(of: .oxygen) == 0.4)
        }
    }

    @Test
    func updatingWithFractionalPressure() async throws {
        try await given {
            (blend: try Blend<Unblended>().adding(.oxygen, pressure: 0.8),
             update: try FractionalPressure(of: .oxygen, fractionalPressure: 0.4))
        } when: { input in
            try input.blend.updating(input.update)
        } then: { input, result in
            #expect(input.blend.fractionalPressure(of: .oxygen) == 0.8)
            #expect(result.components().count == 1)
            #expect(result.fractionalPressure(of: .oxygen) == 0.4)
        }
    }

    @Test
    func fillWithValidInput() async throws {
        try await given {
            Blend<Unblended>()
        } when: { blend in
            var blend = blend
            try blend.fill(with: Oxygen())
            return blend
        } then: { (_: Blend<Unblended>, result: Blend<Unblended>) in
            #expect(result.components().count == 1)
            #expect(result.fractionalPressure(of: .oxygen) == 1)
        }
    }

    @Test
    func fillingWithValidInput() async throws {
        try await given {
            Blend<Unblended>()
        } when: { blend in
            try blend.filling(with: Oxygen())
        } then: { _, result in
            #expect(result.components().count == 1)
            #expect(result.fractionalPressure(of: .oxygen) == 1)
            #expect(result.components().first.forceUnwrap().isEqual(to: .oxygen))
        }
    }

    @Test
    func blendWithValidInput() async throws {
        try await given {
            try Blend<Unblended>().filling(with: Oxygen())
        } when: { blend in
            try blend.blend()
        } then: { _, result in
            let oxygen = try result.fractionalPressure(of: .oxygen)
            #expect(result.components().count == 1)
            #expect(oxygen.value == 1)
        }
    }

    @Test(.tags(.error))
    func blendWithInvalidInput() async throws {
        try await given {
            let blend = try Blend<Unblended>().adding(.oxygen, pressure: 0.1)
            return (blend: blend, expectedError: Error.blend(.totalPressure(0.1, blend), "Blend<Unblended>.blend()"))
        } when: { input in
            try expectThrowsError(
                when: try input.blend.blend(),
                then: input.expectedError) {
                    #expect($0.localizationValue == "dive.kit.error.blend.total.pressure")
                }
        }
    }

    @Test
    func initializeWithFractionalPressures() async throws {
        try await given {
            (oxygen: try FractionalPressure(of: .oxygen, fractionalPressure: 0.40),
             nitrogen: try FractionalPressure(of: .nitrogen, fractionalPressure: 0.60))
        } when: { input in
            try Blend<Unblended>(input.oxygen, input.nitrogen).blend()
        } then: { input, result in
            let oxygen = try result.fractionalPressure(of: .oxygen)
            let nitrogen = try result.fractionalPressure(of: .nitrogen)
            #expect(oxygen == input.oxygen)
            #expect(nitrogen == input.nitrogen)
            #expect(result.totalPressure == 1.0)
            #expect(result.components().count == 2)
        }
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
    func fillReplacesFractionOfGasAlreadyPresent(fill: Fill) async throws {
        try await given {
            try Blend<Unblended>()
                .adding(.oxygen, pressure: 0.25)
                .adding(.nitrogen, pressure: 0.5)
        } when: { blend in
            try fill.run(on: blend)
        } then: { _, result in
            #expect(result.fractionalPressure(of: .oxygen) == 0.25)
            #expect(result.fractionalPressure(of: .nitrogen) == 0.75)
            #expect(throws: Never.self) { try result.blend() }
        }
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
