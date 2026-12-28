import Darwin

/// Memoria de una app con todos sus procesos auxiliares, o de un proceso suelto.
public struct ProcessGroup: Identifiable, Equatable, Sendable {
    /// Ruta del paquete `.app` o del ejecutable.
    public var path: String
    public var name: String
    public var footprint: UInt64
    public var processCount: Int

    public var id: String { path }

    public init(path: String, name: String, footprint: UInt64, processCount: Int) {
        self.path = path
        self.name = name
        self.footprint = footprint
        self.processCount = processCount
    }
}

public enum ProcessMemory {
    /// Los grupos que más memoria ocupan. Sin privilegios de administrador, macOS
    /// solo deja medir los procesos del propio usuario; el resto se omite.
    public static func topGroups(limit: Int) -> [ProcessGroup] {
        let samples = allPIDs().compactMap { pid -> (path: String, footprint: UInt64)? in
            guard let footprint = footprint(of: pid), let path = path(of: pid) else { return nil }
            return (path, footprint)
        }
        return Array(group(samples).prefix(limit))
    }

    static func group(_ samples: [(path: String, footprint: UInt64)]) -> [ProcessGroup] {
        var groups: [String: ProcessGroup] = [:]
        for sample in samples {
            let path = owningPath(of: sample.path)
            groups[path, default: ProcessGroup(
                path: path, name: displayName(of: path), footprint: 0, processCount: 0
            )].footprint += sample.footprint
            groups[path]?.processCount += 1
        }
        return groups.values.sorted {
            ($0.footprint, $1.path) > ($1.footprint, $0.path)
        }
    }

    /// El `.app` más externo, para que los auxiliares de un navegador cuenten como el navegador.
    static func owningPath(of executable: String) -> String {
        let parts = executable.split(separator: "/", omittingEmptySubsequences: false)
        guard let index = parts.firstIndex(where: { $0.hasSuffix(".app") }) else { return executable }
        return parts[...index].joined(separator: "/")
    }

    static func displayName(of path: String) -> String {
        let last = path.split(separator: "/").last.map(String.init) ?? path
        return last.hasSuffix(".app") ? String(last.dropLast(4)) : last
    }

    private static func allPIDs() -> [pid_t] {
        let estimate = proc_listallpids(nil, 0)
        guard estimate > 0 else { return [] }
        // Margen por si nacen procesos entre las dos llamadas.
        var pids = [pid_t](repeating: 0, count: Int(estimate) + 64)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.stride))
        return pids.prefix(Int(max(0, count))).filter { $0 > 0 }
    }

    /// La misma cifra que muestra la columna «Memoria» del Monitor de Actividad.
    private static func footprint(of pid: pid_t) -> UInt64? {
        var info = rusage_info_v2()
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V2, $0)
            }
        }
        return result == 0 ? info.ri_phys_footprint : nil
    }

    private static func path(of pid: pid_t) -> String? {
        var buffer = [UInt8](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        return length > 0 ? String(decoding: buffer.prefix(Int(length)), as: UTF8.self) : nil
    }
}
