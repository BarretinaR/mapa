import Testing
@testable import MemoryKit

@Suite struct MemoryKitTests {
    private func snapshot(total: UInt64, app: UInt64, cached: UInt64) -> MemorySnapshot {
        MemorySnapshot(total: total, app: app, wired: 10, compressed: 5,
                       cached: cached, swapUsed: 0, pressure: .normal)
    }

    @Test func usedAddsAppWiredAndCompressed() {
        let value = snapshot(total: 100, app: 35, cached: 20)
        #expect(value.used == 50)
        #expect(value.free == 30)
        #expect(value.usedFraction == 0.5)
    }

    @Test func freeNeverUnderflows() {
        #expect(snapshot(total: 100, app: 80, cached: 40).free == 0)
    }

    @Test(arguments: zip([1, 2, 4, 9, nil] as [Int32?],
                         [.normal, .warning, .critical, .unknown, .unknown] as [MemoryPressure]))
    func pressureLevels(level: Int32?, expected: MemoryPressure) {
        #expect(MemoryPressure(kernelLevel: level) == expected)
    }

    @Test func helpersCountAsTheirApp() {
        let groups = ProcessMemory.group([
            ("/usr/bin/tool", 25),
            ("/Applications/Nav.app/Contents/MacOS/Nav", 10),
            ("/Applications/Nav.app/Contents/Frameworks/Nav Helper.app/Contents/MacOS/Nav Helper", 20),
        ])
        #expect(groups == [
            ProcessGroup(path: "/Applications/Nav.app", name: "Nav", footprint: 30, processCount: 2),
            ProcessGroup(path: "/usr/bin/tool", name: "tool", footprint: 25, processCount: 1),
        ])
    }

    @Test func readsTheRealMachine() throws {
        let value = try MemoryReader().snapshot()
        print("Lectura real:", value)
        #expect(value.total >= 1 << 30)
        #expect(value.wired > 0)
        #expect(value.app > 0)
        #expect(value.pressure != .unknown)
        // Con un tamaño de página equivocado, la suma quedaría muy lejos del total.
        #expect(Double(value.used + value.cached) < Double(value.total) * 1.1)
        #expect(Double(value.used + value.cached) > Double(value.total) * 0.2)
    }

    @Test func listsRealProcesses() {
        let groups = ProcessMemory.topGroups(limit: 5)
        print("Procesos:", groups)
        #expect(!groups.isEmpty && groups.count <= 5)
        #expect(groups.allSatisfy { $0.footprint > 0 && !$0.name.isEmpty })
    }
}
