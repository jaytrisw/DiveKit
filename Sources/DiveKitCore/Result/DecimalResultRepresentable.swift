import Foundation

/// A numeric domain value that can be wrapped in a `DecimalResult`.
///
/// Conforming types wrap a raw `Double` and name a unit type. The unit is
/// provided by the calculation result, not by the raw value itself.
///
/// - Since: 1.0.0
public protocol DecimalResultRepresentable: Equatable, ResultRepresentable {
    /// The unit type used when this value appears in a `DecimalResult`.
    ///
    /// - Since: 1.0.0
    associatedtype Unit: UnitRepresentable

    /// The raw numeric value.
    ///
    /// - Since: 1.0.0
    var value: Double { get }

    /// Creates a value from a raw number.
    ///
    /// The number is stored unchanged and is not validated, so `value` returns
    /// the same number. Unit conversion relies on this.
    ///
    /// - Parameter value: The raw numeric value.
    /// - Since: 1.0.0
    init(_ value: Double)
}
