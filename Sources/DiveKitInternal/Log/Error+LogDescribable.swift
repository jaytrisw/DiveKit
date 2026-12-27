import DiveKitCore

/// Allows ``DiveKitCore/Error`` to be the outcome in a log message.
///
/// - Since: 1.0.0
extension Error: LogDescribable {
    /// The category and the payload, without the call site, which the entry has.
    ///
    /// - Since: 1.0.0
    package var logDescription: String {
        switch self {
            case let .negative(negative, _): "negative \(negative.logDescription)"
            case let .tank(tank, _): "invalid tank, \(tank.logDescription)"
            case let .blend(blend, _): "invalid blend, \(blend.logDescription)"
            case let .range(range, _): "out of range, \(range.logDescription)"
            case let .gas(gas, _): "invalid gas, \(gas.logDescription)"
        }
    }
}

private extension Error.Negative {
    var logDescription: String {
        switch self {
            case let .depth(depth): "depth \(depth.value)"
            case let .fractionalPressure(value): "fractional pressure \(value)"
            case let .partialPressure(value): "partial pressure \(value)"
            case let .minutes(minutes): "minutes \(minutes.value)"
            case let .pressure(pressure): "pressure \(pressure.value)"
            case let .volume(volume): "volume \(volume.value)"
            case let .weight(weight): "weight \(weight.value)"
        }
    }
}

private extension Error.Tank {
    /// Leaves out the tank, which is one of the inputs.
    var logDescription: String {
        switch self {
            case let .ratedPressure(pressure, _): "rated pressure \(pressure.value)"
            case let .volume(volume, _): "volume \(volume.value)"
        }
    }
}

private extension Error.Blend {
    var logDescription: String {
        switch self {
            case let .totalPressure(value, blend): "total pressure \(value) in \(blend.logDescription)"
            case let .pressureRange(value, blend): "pressure \(value) in \(blend.logDescription)"
            case let .gasAlreadyPresent(gas, blend): "\(AnyGas(gas).logDescription) already in \(blend.logDescription)"
            case let .gasNotPresent(gas, blend): "\(AnyGas(gas).logDescription) not in \(blend.logDescription)"
        }
    }
}

private extension Error.Range {
    var logDescription: String {
        switch self {
            case let .lowerBound(provided, expected): "\(provided) is below the lower bound \(expected)"
            case let .upperBound(provided, expected): "\(provided) is above the upper bound \(expected)"
        }
    }
}

private extension Error.Gas {
    var logDescription: String {
        switch self {
            case let .metabolic(gas): "\(AnyGas(gas).logDescription) is metabolic"
            case let .unmodeled(gas): "\(AnyGas(gas).logDescription) is not modeled"
        }
    }
}
