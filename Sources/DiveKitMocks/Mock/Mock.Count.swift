public extension Mock {
    /// The number of calls a verification expects.
    ///
    /// ```swift
    /// verify(mock).gaugePressure(at: .any).called(2)
    /// verify(mock).gaugePressure(at: .any).called(.atLeast(1))
    /// ```
    ///
    /// - Since: 1.0.0
    enum Count: Sendable, Equatable {
        /// Exactly the given number of calls.
        ///
        /// - Since: 1.0.0
        case exactly(_ count: Int)

        /// The given number of calls or more.
        ///
        /// - Since: 1.0.0
        case atLeast(_ count: Int)

        /// The given number of calls or fewer.
        ///
        /// - Since: 1.0.0
        case atMost(_ count: Int)
    }
}

public extension Mock.Count {
    /// Exactly one call.
    ///
    /// - Since: 1.0.0
    static var once: Self { .exactly(1) }

    /// No calls.
    ///
    /// - Since: 1.0.0
    static var never: Self { .exactly(0) }
}

/// Allows an exact count to be written as an integer literal.
///
/// - Since: 1.0.0
extension Mock.Count: ExpressibleByIntegerLiteral {
    /// Creates an exact count from an integer literal.
    ///
    /// - Parameter value: The number of calls.
    /// - Since: 1.0.0
    public init(integerLiteral value: Int) {
        self = .exactly(value)
    }
}

/// Allows a count to be described in a failure message.
///
/// - Since: 1.0.0
extension Mock.Count: CustomStringConvertible {
    /// The count in words, such as "at least 2".
    ///
    /// - Since: 1.0.0
    public var description: String {
        switch self {
        case let .exactly(count): "exactly \(count)"
        case let .atLeast(count): "at least \(count)"
        case let .atMost(count): "at most \(count)"
        }
    }
}

extension Mock.Count {
    func includes(_ calls: Int) -> Bool {
        switch self {
        case let .exactly(count): calls == count
        case let .atLeast(count): calls >= count
        case let .atMost(count): calls <= count
        }
    }
}
