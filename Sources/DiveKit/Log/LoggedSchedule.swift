import DiveKitCore
import DiveKitInternal

/// A schedule with what its segments do not show about the gases, for a log message.
struct LoggedSchedule: LogDescribable {
    let schedule: Calculation<DecompressionSchedule>

    /// Every gas that was offered, with its switch depth, in the order given.
    let switches: [Buhlmann.Ascent.GasSwitch]

    /// The switches that were tried before the first stop and undone.
    let undone: [Buhlmann.Ascent.GasSwitch]

    /// The switches and then the segments, because OSLog cuts the end of a long
    /// line, or only the segments if no gases were offered.
    var logDescription: String {
        guard !switches.isEmpty else { return schedule.logDescription }
        return "switches [\(switches.map(description).joined(separator: ", "))] and segments \(schedule.logDescription)"
    }
}

private extension LoggedSchedule {
    /// Returns the gas and its switch depth, and whether the switch was undone and
    /// the gas never breathed.
    func description(of gasSwitch: Buhlmann.Ascent.GasSwitch) -> String {
        let isBreathed = schedule.result.segments.contains { $0.blend == gasSwitch.blend }
        let notes = [undone.contains(gasSwitch) ? "undone" : nil, isBreathed ? nil : "unused"]
            .compactMap { $0 }
            .joined(separator: " and ")
        return "\(gasSwitch.blend.logDescription) at \(gasSwitch.depth)" + (notes.isEmpty ? "" : " \(notes)")
    }
}
