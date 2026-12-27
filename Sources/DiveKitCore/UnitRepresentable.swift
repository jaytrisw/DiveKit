import Foundation

/// A unit that can be attached to calculation results and converted to other
/// units of the same type.
///
/// Unit types conform to `Equatable` and `Sendable` so results can be compared
/// and safely passed across concurrency domains.
///
/// - Since: 1.0.0
public protocol UnitRepresentable: Equatable, Sendable {
    /// The number of base units in one of this unit.
    ///
    /// Each unit type has one base unit, whose coefficient is `1`: meters,
    /// kilograms, bars, or liters, and for a rate, one of these per minute. A
    /// coefficient is finite and greater than zero.
    ///
    /// - Since: 1.0.0
    var coefficient: Double { get }
}
