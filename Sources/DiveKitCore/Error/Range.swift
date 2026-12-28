import Foundation

public extension Error {
    /// Payloads for range validation errors.
    ///
    /// Later releases can add cases, so a `switch` over a payload needs an
    /// `@unknown default` case.
    ///
    /// - Since: 1.0.0
    #if hasAttribute(nonexhaustive) // Swift 6.2.3
    @nonexhaustive
    #endif
    enum Range: Sendable {
        /// A value was below the expected lower bound.
        ///
        /// - Since: 1.0.0
        case lowerBound(_ provided: Double, _ expected: Double)
        /// A value was above the expected upper bound.
        ///
        /// - Since: 1.0.0
        case upperBound(_ provided: Double, _ expected: Double)
    }
}

/// Allows range payloads to be compared.
///
/// - Since: 1.0.0
extension Error.Range: Equatable {}
