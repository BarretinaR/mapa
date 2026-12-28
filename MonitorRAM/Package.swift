// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MonitorRAM",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "MemoryKit"),
        .executableTarget(name: "MonitorRAM", dependencies: ["MemoryKit"]),
        .testTarget(name: "MemoryKitTests", dependencies: ["MemoryKit"]),
        .testTarget(name: "MonitorRAMTests", dependencies: ["MonitorRAM", "MemoryKit"]),
    ]
)
