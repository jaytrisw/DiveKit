import Foundation
import DiveKitCore
import DiveKitInternal

package extension Blend where State == Blended {
    /// Creates a blended gas mixture from the supplied fractional pressures.
    ///
    /// - Parameter fractionalPressures: A variadic list of fractional pressures.
    ///
    /// ```swift
    /// let blend = Blend<Blended>(
    ///     FractionalPressure(.oxygen, fractionalPressure: 0.21),
    ///     FractionalPressure(.nitrogen, fractionalPressure: 0.79))
    /// ```
    ///
    /// - Note: The provided values are assumed to already form a valid blended state.
    /// - Since: 1.0.0
    init<each Gas: GasRepresentable>(_ fractionalPressures: repeat FractionalPressure<each Gas>) {
        self.init(repeat ((each fractionalPressures).gas, (each fractionalPressures).value))
    }
}

public extension Blend where State == Unblended {
    /// Creates an unblended gas mixture from the supplied fractional pressures.
    ///
    /// - Parameter fractionalPressures: A variadic list of fractional pressures.
    /// - Throws: `Error.blend` if more than one fractional pressure is for the
    ///   same gas.
    ///
    /// ```swift
    /// let blend = try Blend<Unblended>(
    ///     FractionalPressure(of: .oxygen, fractionalPressure: 0.32),
    ///     FractionalPressure(of: .nitrogen, fractionalPressure: 0.68))
    /// ```
    ///
    /// - Note: The resulting blend requires validation using ``blend()``
    ///   before it can be used as a blended state.
    /// - Since: 1.0.0
    init<each Gas: GasRepresentable>(_ fractionalPressures: repeat FractionalPressure<each Gas>) throws(Error) {
        self.init()
        for fractionalPressure in repeat each fractionalPressures {
            guard !contains(fractionalPressure.gas) else {
                throw .blend(.gasAlreadyPresent(fractionalPressure.gas, self), .from(Self.self))
            }
            set(fractionalPressure)
        }
    }
}
