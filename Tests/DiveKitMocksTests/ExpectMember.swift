import DiveKit
import DiveKitMocks
import DiveKitTestSupport
import Testing

/// Checks one member of a calculator mock that allows calls with no given result.
///
/// The mock must return what the real calculator does until it is given
/// a result, record both calls, and count only calls whose arguments all match.
///
/// - Parameters:
///   - mock: The mock.
///   - call: Calls the member.
///   - results: What the real calculator returns for the same call, and a
///     different result to give the member.
///   - stub: The member, with the arguments of `call`.
///   - matching: The same member, to verify.
///   - different: The member with one argument at a time changed.
func expectMember<Mocked: Mocking, Input: Sendable, Output: Equatable & Sendable>(
    of mock: Mocked,
    call: (Mocked) throws -> Output,
    results: (calculated: Output, given: Output),
    for stub: (Mocked.Stubs) -> Mock.Member<Mock.Stubbing, Mocked.Stubs, Input, Output, DiveKit.Error>,
    matching: (Mocked.Verification) -> Mock.Member<Mock.Verifying, Mocked.Verification, Input, Output, DiveKit.Error>,
    butNot different: [(Mocked.Verification) -> Mock.Member<Mock.Verifying, Mocked.Verification, Input, Output, DiveKit.Error>],
    sourceLocation: SourceLocation = #_sourceLocation) async throws {
        try await given {
            mock
        } when: { mock in
            let calculated = try call(mock)
            stub(given(mock)).willReturn(results.given)
            return [calculated, try call(mock)]
        } then: { mock, outputs in
            #expect(results.given != results.calculated, "The given result must differ.", sourceLocation: sourceLocation)
            #expect(outputs == [results.calculated, results.given], sourceLocation: sourceLocation)
            try #expect(matching(verify(mock)).calls.map { try $0.output.get() } == outputs, sourceLocation: sourceLocation)
            for member in different {
                #expect(member(verify(mock)).calls.isEmpty, sourceLocation: sourceLocation)
            }
        }
    }
