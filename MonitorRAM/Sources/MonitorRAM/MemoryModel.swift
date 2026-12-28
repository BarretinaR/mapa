import MemoryKit
import Observation
import os

@MainActor
@Observable
final class MemoryModel {
    static let interval: Duration = .seconds(3)
    /// 60 muestras cada 3 segundos: los últimos 3 minutos.
    static let historyLimit = 60

    private(set) var snapshot: MemorySnapshot?
    private(set) var history: [Double] = []
    private(set) var topGroups: [ProcessGroup] = []

    @ObservationIgnored private let reader = MemoryReader()
    @ObservationIgnored private let logger = Logger(subsystem: "app.monitorram", category: "memoria")

    init() {
        refresh()
        Task { [weak self] in
            while true {
                try? await Task.sleep(for: Self.interval)
                guard let self else { return }
                self.refresh()
            }
        }
    }

    /// Estado fijo, sin muestreo, para pruebas.
    init(snapshot: MemorySnapshot?, history: [Double], topGroups: [ProcessGroup]) {
        self.snapshot = snapshot
        self.history = history
        self.topGroups = topGroups
    }

    private func refresh() {
        do {
            let current = try reader.snapshot()
            snapshot = current
            history = (history + [current.usedFraction]).suffix(Self.historyLimit)
        } catch {
            // Mejor no mostrar nada que una cifra antigua que parezca actual.
            snapshot = nil
            logger.error("No se pudo leer la memoria: \(String(describing: error), privacy: .public)")
        }
        topGroups = ProcessMemory.topGroups(limit: 6)
    }
}
