import DiveKit
import SwiftUI

@main
struct DiveLogApp: App {
    init() {
        Localization.standard.set(.catalog(in: .main))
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
            ShareLink(item: exportedDepth)
        }
    }

    var exportedDepth: String {
        maximumDepth.formatted(
            .depth(.meters, style: .short)
                .locale(Locale(identifier: "en_US")))
    }
}
