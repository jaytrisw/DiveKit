import DiveKit
import SwiftUI

@main
struct DiveLogApp: App {
    init() {
        Localization.standard.set(.catalog(in: .main))

        if let locale = UserDefaults.standard.string(forKey: "locale") {
            Localization.standard.set(Locale(identifier: locale))
        }
    }

    var body: some Scene {
        WindowGroup {
            DiveSummary()
        }
    }
}

struct DiveSummary: View {
    let maximumDepth = Depth(18.5)
    let gasUsed = Volume(1_680)

    var body: some View {
        List {
            LabeledContent(
                Depth.Unit.meters.localizedTitle,
                value: maximumDepth.formatted(.depth(.meters, style: .full)))
            LabeledContent(
                Volume.Unit.liters.localizedTitle,
                value: gasUsed.formatted(.volume(.liters, style: .short)))
            ShareLink(item: exportedDive)
        }
    }

    var exportedDive: String {
        Localization.standard.withLocale(Locale(identifier: "en_US")) {
            let depth = maximumDepth.formatted(.depth(.meters, style: .short))
            let gas = gasUsed.formatted(.volume(.liters, style: .short))
            return "\(depth); \(gas)"
        }
    }
}
