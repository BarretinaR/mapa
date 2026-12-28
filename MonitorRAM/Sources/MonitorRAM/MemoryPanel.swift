import AppKit
import Charts
import MemoryKit
import SwiftUI

struct MemoryPanel: View {
    let model: MemoryModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let snapshot = model.snapshot {
                SummaryView(snapshot: snapshot)
                BreakdownView(snapshot: snapshot)
                HistoryView(history: model.history)
            } else {
                Text("No se pudo leer el estado de la memoria.")
                    .foregroundStyle(.secondary)
            }
            Divider()
            TopGroupsView(groups: model.topGroups)
            Divider()
            HStack {
                Button("Monitor de Actividad", action: openActivityMonitor)
                Spacer()
                Button("Salir") { NSApplication.shared.terminate(nil) }
                    .keyboardShortcut("q")
            }
        }
        .padding(16)
        .frame(width: 320)
    }

    private func openActivityMonitor() {
        guard let url = NSWorkspace.shared.urlForApplication(
            withBundleIdentifier: "com.apple.ActivityMonitor") else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }
}

private struct SummaryView: View {
    let snapshot: MemorySnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(snapshot.usedFraction.asPercent)
                    .font(.system(size: 34, weight: .semibold))
                    .monospacedDigit()
                Spacer()
                Text("\(snapshot.used.asMemory) de \(snapshot.total.asMemory)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Label {
                Text(snapshot.pressure.title)
            } icon: {
                Image(systemName: snapshot.pressure.symbol)
                    .foregroundStyle(snapshot.pressure.color)
            }
            .help("La presión indica si falta memoria de verdad. Un uso alto con presión normal no es un problema.")
        }
    }
}

private struct BreakdownView: View {
    let snapshot: MemorySnapshot

    private struct Part: Identifiable {
        let name: String
        let bytes: UInt64
        let color: Color
        let help: String
        var id: String { name }
    }

    private var parts: [Part] {
        [
            Part(name: "Apps", bytes: snapshot.app, color: .blue,
                 help: "Memoria que usan las apps y los procesos."),
            Part(name: "Sistema", bytes: snapshot.wired, color: .orange,
                 help: "Memoria reservada por macOS que no se puede liberar."),
            Part(name: "Comprimida", bytes: snapshot.compressed, color: .purple,
                 help: "Espacio que ocupa la memoria comprimida."),
            Part(name: "Caché", bytes: snapshot.cached, color: .gray,
                 help: "Archivos en caché. macOS la libera cuando hace falta."),
            Part(name: "Libre", bytes: snapshot.free, color: .gray.opacity(0.25),
                 help: "Memoria sin usar."),
        ]
    }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { proxy in
                let sum = max(1, parts.reduce(0.0) { $0 + Double($1.bytes) })
                let width = max(0, proxy.size.width - 2 * CGFloat(parts.count - 1))
                HStack(spacing: 2) {
                    ForEach(parts) { part in
                        Rectangle()
                            .fill(part.color)
                            .frame(width: width * Double(part.bytes) / sum)
                    }
                }
            }
            .frame(height: 12)
            .clipShape(.rect(cornerRadius: 4))
            .accessibilityHidden(true)
            .padding(.bottom, 4)

            ForEach(parts) { part in
                row(part.name, part.bytes, color: part.color).help(part.help)
            }
            row("Swap en disco", snapshot.swapUsed, color: nil)
                .help("Memoria que macOS ha movido al disco. No cuenta como RAM.")
        }
    }

    private func row(_ name: String, _ bytes: UInt64, color: Color?) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color ?? .clear)
                .frame(width: 10, height: 10)
            Text(name)
            Spacer()
            Text(bytes.asMemory)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

private struct HistoryView: View {
    let history: [Double]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Uso en los últimos 3 minutos")
                .font(.caption)
                .foregroundStyle(.secondary)
            Chart {
                ForEach(Array(history.enumerated()), id: \.offset) { index, value in
                    // La muestra más reciente queda siempre pegada a la derecha.
                    let x = MemoryModel.historyLimit - history.count + index
                    LineMark(x: .value("Muestra", x), y: .value("Uso", value))
                        .foregroundStyle(.blue)
                }
            }
            .chartXScale(domain: 0...(MemoryModel.historyLimit - 1))
            .chartYScale(domain: 0...1)
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(values: [0, 0.5, 1]) { mark in
                    AxisGridLine()
                    AxisValueLabel {
                        if let value = mark.as(Double.self) { Text(value.asPercent) }
                    }
                }
            }
            .frame(height: 56)
            .accessibilityLabel("Uso de memoria en los últimos 3 minutos")
        }
    }
}

private struct TopGroupsView: View {
    let groups: [ProcessGroup]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Mayor consumo")
                .font(.caption)
                .foregroundStyle(.secondary)
                .help("Solo procesos de tu usuario; macOS no permite medir los demás sin permisos de administrador.")
            ForEach(groups) { group in
                HStack(spacing: 8) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: group.path))
                        .resizable()
                        .frame(width: 16, height: 16)
                        .accessibilityHidden(true)
                    Text(group.name).lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Text(group.footprint.asMemory)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .contentShape(.rect)
                .help(group.processCount == 1 ? "1 proceso" : "\(group.processCount) procesos")
                .accessibilityElement(children: .combine)
            }
        }
    }
}
