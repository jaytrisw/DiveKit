import Foundation
import DiveKitCore
import DiveKitInternal

public extension Blend where State == Blended {
    /// Returns the fractional pressure of a specific gas in the blend.
    ///
    /// - Parameter gas: The gas whose fractional pressure should be retrieved.
    /// - Returns: A ``FractionalPressure`` representing the gas's contribution to the blend.
    /// - Throws: `Error.negative` if the stored fractional pressure is
    ///   negative, or `Error.range` if it is not finite or is greater than `1`.
    ///
    /// ```swift
    /// let oxygenFractionalPressure = try blend.fractionalPressure(of: .oxygen)
    /// ```
    ///
    /// - Note: The ``Blend`` must already be in a valid blended state.
    /// - Since: 1.0.0
    func fractionalPressure<Gas: GasRepresentable>(of gas: Gas) throws(Error) -> FractionalPressure<Gas> {
        try .init(of: gas, fractionalPressure: fractionalPressure(of: gas))
    }
}

extension Blend where State == Blended {
    /// The fraction of each gas in the blend, keyed by type-erased gas identity.
    var fractions: [AnyGas: Double] {
        Dictionary(components().map { (AnyGas($0), fractionalPressure(of: $0)) }) { $1 }
    }
}
