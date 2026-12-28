import Foundation
import MemoryKit
import SwiftUI

private let spanish = Locale(identifier: "es_ES")

extension UInt64 {
    var asMemory: String {
        Int64(clamping: self).formatted(
            .byteCount(style: .memory, spellsOutZero: false).locale(spanish))
    }
}

extension Double {
    var asPercent: String {
        formatted(.percent.precision(.fractionLength(0)).locale(spanish))
    }
}

extension MemoryPressure {
    var title: String {
        switch self {
        case .normal: "Presión normal"
        case .warning: "Presión elevada"
        case .critical: "Presión crítica"
        case .unknown: "Presión desconocida"
        }
    }

    var symbol: String {
        switch self {
        case .normal: "checkmark.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .critical: "exclamationmark.octagon.fill"
        case .unknown: "questionmark.circle"
        }
    }

    var color: Color {
        switch self {
        case .normal: .green
        case .warning: .orange
        case .critical: .red
        case .unknown: .secondary
        }
    }
}
