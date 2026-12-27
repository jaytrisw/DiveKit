public extension Mock {
    /// A condition on one argument of a call.
    ///
    /// Generic members need the argument's type, so `.any` has to name it:
    ///
    /// ```swift
    /// verify(mock)
    ///     .partialPressure(of: Mock.Parameter<Oxygen>.any, in: .any, at: .value(30))
    ///     .called(.once)
    /// ```
    ///
    /// - Since: 1.0.0
    struct Parameter<Value>: Sendable {
        let matches: @Sendable (Value) -> Bool
    }
}

public extension Mock.Parameter {
    /// A condition that every argument meets.
    ///
    /// - Since: 1.0.0
    static var any: Self {
        .init { _ in true }
    }

    /// Returns a condition that only an equal argument meets.
    ///
    /// Use ``any`` for a floating-point argument that DiveKit calculates, and
    /// compare the recorded ``Mock/Call/input`` within a tolerance instead.
    ///
    /// - Parameter value: The value to compare the argument with.
    /// - Returns: The condition.
    /// - Since: 1.0.0
    static func value(_ value: Value) -> Self where Value: Equatable & Sendable {
        .init { $0 == value }
    }

    /// Returns a condition that only an equal pair of pressures meets.
    ///
    /// - Parameters:
    ///   - start: The pressure at the start of the segment, in atmospheres.
    ///   - end: The pressure at the end of the segment, in atmospheres.
    /// - Returns: The condition.
    /// - Since: 1.0.0
    static func value(from start: Double, to end: Double) -> Self where Value == (from: Double, to: Double) {
        .init { $0 == (start, end) }
    }
}
