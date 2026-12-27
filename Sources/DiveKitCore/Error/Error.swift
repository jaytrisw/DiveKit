import Foundation

/// The domain error type thrown by DiveKit calculations and validation APIs.
///
/// Throwing APIs in DiveKit use typed throws and throw this error type for
/// recoverable domain failures.
///
/// Later releases can add cases, so a `switch` over an error needs an
/// `@unknown default` case.
///
/// - Since: 1.0.0
#if hasAttribute(nonexhaustive) // Swift 6.2.3
@nonexhaustive
#endif
public enum Error: Swift.Error, Sendable {
    /// A negative input was provided where only nonnegative values are valid.
    ///
    /// - Since: 1.0.0
    case negative(_ negative: Negative, _ callSite: CallSite)
    /// A tank-specific input was invalid.
    ///
    /// - Since: 1.0.0
    case tank(_ tank: Tank, _ callSite: CallSite)
    /// A blend-specific input or invariant was invalid.
    ///
    /// - Since: 1.0.0
    case blend(_ blend: Blend, _ callSite: CallSite)
    /// A value violated an expected bound.
    ///
    /// - Since: 1.0.0
    case range(_ range: Range, _ callSite: CallSite)
    /// A gas was invalid for the operation.
    ///
    /// - Since: 1.0.0
    case gas(_ gas: Gas, _ callSite: CallSite)
}

/// Allows domain errors to be compared.
///
/// - Since: 1.0.0
extension Error: Equatable {}
