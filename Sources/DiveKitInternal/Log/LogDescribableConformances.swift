import DiveKitCore

/// Allows ``DiveKitCore/Depth`` to be an input of a log message.
///
/// - Since: 1.0.0
extension Depth: LogDescribable {}
/// Allows ``DiveKitCore/Mass`` to be an input of a log message.
///
/// - Since: 1.0.0
extension Mass: LogDescribable {}
/// Allows ``DiveKitCore/Minutes`` to be an input of a log message.
///
/// - Since: 1.0.0
extension Minutes: LogDescribable {}
/// Allows ``DiveKitCore/Pressure`` to be an input of a log message.
///
/// - Since: 1.0.0
extension Pressure: LogDescribable {}
/// Allows ``DiveKitCore/Volume`` to be an input of a log message.
///
/// - Since: 1.0.0
extension Volume: LogDescribable {}

/// Allows depth units to be part of a log message.
///
/// - Since: 1.0.0
extension Depth.Unit: LogDescribable {}
/// Allows mass units to be part of a log message.
///
/// - Since: 1.0.0
extension Mass.Unit: LogDescribable {}
/// Allows pressure units to be part of a log message.
///
/// - Since: 1.0.0
extension Pressure.Unit: LogDescribable {}
/// Allows volume units to be part of a log message.
///
/// - Since: 1.0.0
extension Volume.Unit: LogDescribable {}
/// Allows rate units to be part of a log message.
///
/// - Since: 1.0.0
extension RateUnit: LogDescribable where BaseUnit: LogDescribable {
    /// The base unit and the time, such as `bar per minute`.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        switch self {
            case let .perMinute(unit): "\(unit.logDescription) per minute"
        }
    }
}

/// Allows a list to be part of a log message.
///
/// - Since: 1.0.0
extension Array: LogDescribable where Element: LogDescribable {
    /// The descriptions of the elements, in order and in brackets.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "[\(map(\.logDescription).joined(separator: ", "))]"
    }
}

/// Allows ``DiveKitCore/Calculation`` to be the result in a log message.
///
/// - Since: 1.0.0
extension Calculation: LogDescribable where Result: LogDescribable {
    /// The description of the result. The message already has the configuration.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        result.logDescription
    }
}

/// Allows ``DiveKitCore/DecimalResult`` to be the result in a log message.
///
/// - Since: 1.0.0
extension DecimalResult: LogDescribable where Decimal.Unit: LogDescribable {
    /// The number and its unit, such as `4.0 atmospheres`.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "\(value) \(unit.logDescription)"
    }
}

/// Allows ``DiveKitCore/PartialPressure`` to be part of a log message.
///
/// - Since: 1.0.0
extension PartialPressure: LogDescribable {
    /// The pressure in atmospheres.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "\(value) atm"
    }
}

/// Allows ``DiveKitCore/FractionalPressure`` to be an input of a log message.
///
/// - Since: 1.0.0
extension FractionalPressure: LogDescribable {
    /// The gas and its fraction, such as `Oxygen 0.21`.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "\(AnyGas(gas).logDescription) \(value)"
    }
}

/// Allows any gas to be an input of a log message.
///
/// Clients can declare gases, so calculators wrap a gas in `AnyGas` instead of
/// requiring it to conform.
///
/// - Since: 1.0.0
extension AnyGas: LogDescribable {
    /// The name of the gas's type, such as `Oxygen`.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "\(type(of: value.base))"
    }
}

/// Allows ``DiveKitCore/Blend`` to be part of a log message.
///
/// - Since: 1.0.0
extension Blend: LogDescribable {
    /// Each gas and its fraction, or `no gases`.
    ///
    /// The gases are sorted by name, because the order of `components()` changes
    /// with each process launch.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        let gases = components().sorted { AnyGas($0).qualifiedTypeName < AnyGas($1).qualifiedTypeName }
        guard !gases.isEmpty else { return "no gases" }
        return gases
            .map { "\(AnyGas($0).logDescription) \(fractionalPressure(of: $0))" }
            .joined(separator: " ")
    }
}

/// Allows ``DiveKitCore/Tank`` to be an input of a log message.
///
/// - Since: 1.0.0
extension Tank: LogDescribable {
    /// The size, the rated pressure, and the blend.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "\(size.volume.value) \(size.unit.logDescription) rated at \(size.ratedPressure.value) of \(blend.logDescription)"
    }
}

/// Allows ``DiveKitCore/Object`` to be an input of a log message.
///
/// - Since: 1.0.0
extension Object: LogDescribable {
    /// The weight and the volume.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "weight \(weight.value) and volume \(volume.value)"
    }
}

/// Allows ``DiveKitCore/Buoyancy`` to be part of a log message.
///
/// - Since: 1.0.0
extension Buoyancy: LogDescribable {
    /// The state and its force, such as `positive 4.0`.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        switch self {
            case let .positive(force): "positive \(force)"
            case let .negative(force): "negative \(force)"
            case .neutral: "neutral"
        }
    }
}

/// Allows ``DiveKitCore/DiveSegment`` to be part of a log message.
///
/// - Since: 1.0.0
extension DiveSegment: LogDescribable {
    /// The depths, the duration in minutes, and the blend.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "\(start.value) to \(end.value) in \(duration.value) min on \(blend.logDescription)"
    }
}

/// Allows ``DiveKitCore/DecompressionSchedule`` to be the result in a log message.
///
/// - Since: 1.0.0
extension DecompressionSchedule: LogDescribable {
    /// The segments, in order.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        segments.logDescription
    }
}

/// Allows ``DiveKitCore/NoDecompressionLimit`` to be the result in a log message.
///
/// - Since: 1.0.0
extension NoDecompressionLimit: LogDescribable {
    /// The limit in minutes, or why there is none.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        switch self {
            case let .minutes(minutes): "\(minutes.value) minutes"
            case .unlimited: "unlimited"
            case .exceeded: "exceeded"
        }
    }
}

/// Allows ``DiveKitCore/OxygenExposure`` to be the result in a log message.
///
/// - Since: 1.0.0
extension OxygenExposure: LogDescribable {
    /// The pulmonary dose and the central nervous system exposure.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        "\(toxicityUnits) OTU and CNS \(centralNervousSystem.logDescription)"
    }
}

/// Allows a central nervous system exposure to be part of a log message.
///
/// - Since: 1.0.0
extension OxygenExposure.CentralNervousSystem: LogDescribable {
    /// The fraction of the limit, or the segment that the model does not cover.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        switch self {
            case let .fraction(fraction): "\(fraction)"
            case let .undefined(segment): "undefined for \(segment.logDescription)"
        }
    }
}

/// Allows ``DiveKitCore/Configuration`` to start a log message.
///
/// - Since: 1.0.0
extension Configuration: LogDescribable {
    /// The units, the depth per atmosphere, and the weight of the water.
    ///
    /// Some calculations use only the depth per atmosphere and others only the
    /// weight, so a custom water model needs both.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        let increase = water.pressure(units).increase
        let weight = water.weight(units)
        return "\(units), \(increase.value) \(increase.unit.logDescription) per atm, "
            + "\(weight.value) \(weight.unit.logDescription) per \(weight.volume.logDescription)"
    }
}
