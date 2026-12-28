import Darwin

public enum MemoryReaderError: Error {
    case hostStatistics(kern_return_t)
    case sysctl(name: String, errno: Int32)
}

/// Lee los contadores de memoria del kernel.
public struct MemoryReader {
    // `mach_host_self()` añade una referencia al puerto en cada llamada; se pide una sola vez.
    private let host = mach_host_self()

    public init() {}

    public func snapshot() throws -> MemorySnapshot {
        let stats = try vmStatistics()

        // 16 KB en Apple Silicon y 4 KB en Intel: hay que preguntarlo, no suponerlo.
        var pageSize: vm_size_t = 0
        let result = host_page_size(host, &pageSize)
        guard result == KERN_SUCCESS else { throw MemoryReaderError.hostStatistics(result) }
        let page = UInt64(pageSize)

        let anonymous = UInt64(stats.internal_page_count)
        let purgeable = UInt64(stats.purgeable_count)

        return MemorySnapshot(
            total: try sysctl("hw.memsize", initial: UInt64(0)),
            app: (anonymous > purgeable ? anonymous - purgeable : 0) * page,
            wired: UInt64(stats.wire_count) * page,
            compressed: UInt64(stats.compressor_page_count) * page,
            cached: (UInt64(stats.external_page_count) + purgeable) * page,
            swapUsed: try sysctl("vm.swapusage", initial: xsw_usage()).xsu_used,
            pressure: MemoryPressure(
                kernelLevel: try? sysctl("kern.memorystatus_vm_pressure_level", initial: Int32(0)))
        )
    }

    private func vmStatistics() throws -> vm_statistics64 {
        var stats = vm_statistics64()
        let capacity = MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size
        var count = mach_msg_type_number_t(capacity)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: capacity) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { throw MemoryReaderError.hostStatistics(result) }
        return stats
    }

    /// `T` debe ser el tipo C trivial que devuelve ese sysctl.
    private func sysctl<T: BitwiseCopyable>(_ name: String, initial: T) throws -> T {
        var value = initial
        var size = MemoryLayout<T>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else {
            throw MemoryReaderError.sysctl(name: name, errno: errno)
        }
        return value
    }
}
