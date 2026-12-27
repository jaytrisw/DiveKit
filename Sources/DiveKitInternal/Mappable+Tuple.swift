import Foundation
import DiveKitCore

package extension Mappable {
    /// Pairs this value with another value.
    ///
    /// Use this helper when a later step needs both values, instead of storing
    /// one of them in a local.
    ///
    /// - Parameter other: A closure that produces the other value.
    /// - Returns: A ``Tuple`` where `first` is `self` and `second` is the result
    ///   of `other`.
    /// - Throws: The error thrown by `other`.
    ///
    /// ```swift
    /// let volumeAtDepth = try volume
    ///     .with { () throws(Error) in
    ///         try configuration.atmospheresAbsolute(at: depth, callSite)
    ///     }
    ///     .map { $0.first.value / $0.second.result.value }
    /// ```
    ///
    /// - Since: 1.0.0
    func with<Other, Failure: Swift.Error>(
        _ other: () throws(Failure) -> Other) throws(Failure) -> Tuple<Self, Other> {
            .init(first: self, second: try other())
        }

    /// Pairs this value with the result of transforming it.
    ///
    /// - Parameter transform: A closure that derives a value from `self`.
    /// - Returns: A ``Tuple`` where `first` is `self` and `second` is the
    ///   transformed value.
    /// - Throws: The error thrown by `transform`.
    ///
    /// ```swift
    /// let pair = 4.0.with { $0 * 2 } // first: 4, second: 8
    /// ```
    ///
    /// - Since: 1.0.0
    func with<Other, Failure: Swift.Error>(
        _ transform: (Self) throws(Failure) -> Other) throws(Failure) -> Tuple<Self, Other> {
            .init(first: self, second: try transform(self))
        }
}
