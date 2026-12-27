import Foundation
import DiveKitCore

/// A marker protocol that provides package-internal mapping helpers.
///
/// Types conforming to ``Mappable`` gain access to `map` and `with`,
/// which transform values and pair them inline.
///
/// Unlike standard `map` operations on collections or optionals, these methods
/// operate on the instance itself. They are used heavily in calculation
/// pipelines so validation, transformation, and typed error propagation can
/// stay in a single expression.
///
/// ```swift
/// struct Value: Mappable {
///     let number: Int
/// }
///
/// let value = Value(number: 2)
///
/// let result = value.map { $0.number * 2 } // 4
/// ```
///
/// - Since: 1.0.0
@_marker
package protocol Mappable {}

package extension Mappable {
    /// Transforms the instance using the provided closure.
    ///
    /// - Parameter transform: A closure that transforms `self`.
    /// - Returns: The result of applying `transform` to `self`.
    /// - Throws: The error thrown by `transform`.
    ///
    /// ```swift
    /// let value = 2.0
    /// let result = value.map { $0 * 3 } // 6
    /// ```
    ///
    /// - Since: 1.0.0
    func map<Transform, Failure: Swift.Error>(
        _ transform: (Self) throws(Failure) -> Transform) throws(Failure) -> Transform {
            try transform(self)
        }
}

/// Allows blends to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension Blend: Mappable {}
/// Allows buoyancy values to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension Buoyancy: Mappable {}
/// Allows calculations to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension Calculation: Mappable {}
/// Allows raw decimal values to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension Double: Mappable {}
/// Allows physical objects to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension Object: Mappable {}
/// Allows fractional pressures to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension FractionalPressure: Mappable {}
/// Allows oxygen exposures to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension OxygenExposure: Mappable {}
/// Allows partial pressures to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension PartialPressure: Mappable {}
/// Allows tanks to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension Tank: Mappable {}
/// Allows internal tuples to be transformed with the internal mapping helpers.
///
/// - Since: 1.0.0
extension Tuple: Mappable {}
