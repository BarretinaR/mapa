import SwiftUI

@main
struct MonitorRAMApp: App {
    @State private var model = MemoryModel()

    var body: some Scene {
        MenuBarExtra {
            MemoryPanel(model: model)
        } label: {
            HStack {
                Image(systemName: "memorychip")
                Text(model.snapshot?.usedFraction.asPercent ?? "—")
            }
            .accessibilityLabel("Memoria en uso")
            .accessibilityValue(model.snapshot?.usedFraction.asPercent ?? "sin datos")
        }
        .menuBarExtraStyle(.window)
    }
}
