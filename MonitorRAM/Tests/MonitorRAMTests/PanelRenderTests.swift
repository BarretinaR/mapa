import AppKit
import MemoryKit
import SwiftUI
import Testing
@testable import MonitorRAM

@MainActor
@Suite struct PanelRenderTests {
    /// Dibuja el panel con datos de ejemplo. Con SNAPSHOT_DIR definido, guarda los PNG.
    @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
    func rendersPanel(appearance: NSAppearance.Name) throws {
        let gb: UInt64 = 1 << 30
        let model = MemoryModel(
            snapshot: MemorySnapshot(
                total: 16 * gb, app: 6 * gb, wired: 2 * gb, compressed: gb,
                cached: 4 * gb, swapUsed: gb / 2, pressure: .normal),
            history: (0..<45).map { 0.5 + 0.08 * sin(Double($0) / 5) },
            topGroups: [
                ProcessGroup(path: "/System/Applications/Mail.app", name: "Mail",
                             footprint: gb, processCount: 3),
                ProcessGroup(path: "/bin/zsh", name: "zsh", footprint: gb / 100, processCount: 1),
            ])

        let view = NSHostingView(rootView: MemoryPanel(model: model)
            .background(Color(nsColor: .windowBackgroundColor)))
        view.appearance = NSAppearance(named: appearance)
        view.frame = NSRect(origin: .zero, size: view.fittingSize)
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless,
                              backing: .buffered, defer: false)
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        #expect(view.frame.width == 320)
        #expect(view.frame.height > 300)

        let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let png = try #require(bitmap.representation(using: .png, properties: [:]))
        if let directory = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"] {
            let name = appearance == .aqua ? "claro.png" : "oscuro.png"
            try png.write(to: URL(filePath: directory).appending(path: name))
        }
    }
}
