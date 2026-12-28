/// Estado de la memoria en un instante. Todas las cantidades están en bytes.
public struct MemorySnapshot: Equatable, Sendable {
    public var total: UInt64
    /// Memoria que usan las apps y los procesos.
    public var app: UInt64
    /// Memoria reservada por el sistema, que no se puede comprimir ni pasar a disco.
    public var wired: UInt64
    /// Espacio físico que ocupa la memoria comprimida.
    public var compressed: UInt64
    /// Caché de archivos: macOS la libera en cuanto hace falta.
    public var cached: UInt64
    public var swapUsed: UInt64
    public var pressure: MemoryPressure

    public init(
        total: UInt64, app: UInt64, wired: UInt64, compressed: UInt64,
        cached: UInt64, swapUsed: UInt64, pressure: MemoryPressure
    ) {
        self.total = total
        self.app = app
        self.wired = wired
        self.compressed = compressed
        self.cached = cached
        self.swapUsed = swapUsed
        self.pressure = pressure
    }

    public var used: UInt64 { app + wired + compressed }

    /// Los contadores del kernel no se leen de forma atómica: la suma puede superar el total.
    public var free: UInt64 {
        let occupied = used + cached
        return occupied < total ? total - occupied : 0
    }

    public var usedFraction: Double {
        total == 0 ? 0 : min(1, Double(used) / Double(total))
    }
}

public enum MemoryPressure: Equatable, Sendable {
    case normal, warning, critical, unknown

    /// Valores de `kern.memorystatus_vm_pressure_level`.
    public init(kernelLevel: Int32?) {
        self = switch kernelLevel {
        case 1: .normal
        case 2: .warning
        case 4: .critical
        default: .unknown
        }
    }
}
