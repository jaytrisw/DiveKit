import Foundation

package extension Sequence {
    /// Combines the elements in order. Unlike `reduce`, it keeps the typed error.
    ///
    /// - Parameters:
    ///   - initial: The value to start from.
    ///   - next: A closure that combines the value so far with the next element.
    /// - Returns: The last combined value, or `initial` for an empty sequence.
    /// - Throws: The first error thrown by `next`.
    ///
    /// ```swift
    /// let total = [1, 2, 3].accumulate(from: 0) { $0 + $1 } // 6
    /// ```
    ///
    /// - Since: 1.0.0
    func accumulate<Result, Failure: Swift.Error>(
        from initial: Result,
        _ next: (Result, Element) throws(Failure) -> Result) throws(Failure) -> Result {
            var result = initial
            for element in self {
                result = try next(result, element)
            }
            return result
        }
}
