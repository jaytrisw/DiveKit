@_spi(Experimental) import DiveKit
@_spi(Experimental) import DiveKitMocks
@_spi(Experimental) import DiveKitTestSupport
import Testing

@Suite("Tissue loading mock", .tags(.mocks, .technicalDiving))
struct TissueLoadingMockTests {
    @Test
    func givenTensionLoadsTheCompartment() async throws {
        try await given {
            (mock: Tissue.Loading.Mock(), compartment: try Self.compartment())
        } when: { input in
            given(input.mock).load().willReturn(3)
            return try Self.load(input.compartment, using: input.mock)
        } then: { input, tension in
            #expect(tension == 3)
            verify(input.mock)
                .load(tension: .value(0.7), inspired: .value(from: 1, to: 2), halfTime: .value(5), duration: .value(10)).called(.once)
                .load(tension: .value(0.8)).called(.never)
                .load(inspired: .value(from: 2, to: 1)).called(.never)
                .load(halfTime: .value(10)).called(.never)
                .load(duration: .value(5)).called(.never)
        }
    }

    @Test(.tags(.haldane))
    func unstubbedCallsUseTheOriginal() async throws {
        try await given {
            (mock: Tissue.Loading.Mock(.haldane, unstubbed: .calculates), compartment: try Self.compartment())
        } when: { input in
            try Self.load(input.compartment, using: input.mock)
        } then: { input, tension in
            let expected = Tissue.Loading.haldane.load(0.7, (from: 1, to: 2), 5, 10)
            #expect(tension == expected)
            #expect(verify(input.mock).load().calls.map(\.output) == [.success(expected)])
        }
    }

    private static func compartment() throws -> Tissue.Compartment {
        Tissue.Compartment(try .init(of: .nitrogen, halfTime: .init(5), tension: .init(0.7)))
    }

    private static func load(_ compartment: Tissue.Compartment, using mock: Tissue.Loading.Mock) throws -> Double? {
        try compartment
            .loaded(for: 10, inspired: try .init(of: .nitrogen, from: .init(1), to: .init(2)), using: mock.loading)
            .tracked?
            .tension(of: .nitrogen)
    }
}
