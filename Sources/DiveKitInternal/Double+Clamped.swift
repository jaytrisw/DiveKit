import Foundation

package extension Double {
    /// Clamps the value to the range of the given values.
    ///
    /// Rounding each term of a weighted average separately can push the sum just
    /// past its largest input, which overflows when that input is near the
    /// largest finite `Double`. Clamping to the inputs removes that error.
    ///
    /// - Parameters:
    ///   - first: A value inside the range.
    ///   - rest: The other values inside the range, in any order.
    /// - Returns: The value, or the nearest end of the range if it is outside.
    ///
    /// ```swift
    /// let fraction = 1.2.clamped(toRangeOf: 0, 1) // 1
    /// ```
    ///
    /// - Since: 1.0.0
    func clamped(toRangeOf first: Double, _ rest: Double...) -> Double {
        let lower = rest.reduce(first, Swift.min)
        let upper = rest.reduce(first, Swift.max)
        return Swift.min(Swift.max(self, lower), upper)
    }
}
