import Foundation
import DiveKitCore
import DiveKitInternal

extension GradientFactors {
    /// Returns the gradient factor at a depth during decompression.
    ///
    /// The factor changes linearly with depth, from ``low`` at the first stop to
    /// ``high`` at the surface. It is exact at both ends and never outside them.
    ///
    /// - Parameters:
    ///   - depth: The depth, from `0` to `firstStop`.
    ///   - firstStop: The depth of the first stop, greater than `0`.
    /// - Returns: The gradient factor at `depth`.
    func factor(at depth: Double, firstStop: Double) -> GradientFactor {
        (depth / firstStop)
            .map { low.value * $0 + high.value * (1 - $0) }
            .clamped(toRangeOf: low.value, high.value)
            .map { .init(unchecked: $0) }
    }
}
