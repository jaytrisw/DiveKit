/// A type that records its calls and can be given results to return.
///
/// Use ``given(_:)`` to choose what a mock returns and ``verify(_:)`` to check
/// how it was called.
///
/// ```swift
/// let mock = PhysicsCalculatorMock(.metric, water: .salt)
///
/// given(mock)
///     .gaugePressure(at: .any)
///     .willReturn(.mock(3, unit: .atmospheres, configuration: mock.configuration))
///
/// _ = try mock.gaugePressure(at: 30)
///
/// verify(mock)
///     .gaugePressure(at: .value(30)).called(.once)
/// ```
///
/// - Since: 1.0.0
public protocol Mocking: Sendable {
    /// The members that can be given a result.
    ///
    /// - Since: 1.0.0
    associatedtype Stubs

    /// The members whose calls can be verified.
    ///
    /// - Since: 1.0.0
    associatedtype Verification

    /// The members that can be given a result. Prefer ``given(_:)``.
    ///
    /// - Since: 1.0.0
    var stubs: Stubs { get }

    /// The members whose calls can be verified. Prefer ``verify(_:)``.
    ///
    /// - Since: 1.0.0
    var verification: Verification { get }
}

/// Returns the members of a mock, to choose what they return.
///
/// When several results match a call, they are used in the order they were
/// given. The last one is kept and returned by every later call.
///
/// ```swift
/// given(mock)
///     .gaugePressure(at: .value(-1)).willThrow(error)
///     .gaugePressure(at: .value(30)).willReturn(pressure)
/// ```
///
/// - Parameter mock: The mock to give results to.
/// - Returns: The members of `mock`.
/// - Since: 1.0.0
public func given<Mocked: Mocking>(_ mock: Mocked) -> Mocked.Stubs {
    mock.stubs
}

/// Returns the members of a mock, to check how they were called.
///
/// ```swift
/// verify(mock)
///     .gaugePressure(at: .value(30)).called(.once)
///     .gaugePressure(at: .value(40)).called(.never)
/// ```
///
/// - Parameter mock: The mock to verify.
/// - Returns: The members of `mock`.
/// - Since: 1.0.0
public func verify<Mocked: Mocking>(_ mock: Mocked) -> Mocked.Verification {
    mock.verification
}
