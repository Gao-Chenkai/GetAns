import Foundation
import SwiftUI

// MARK: - Solver mode identifier
// Stable identifier for each solving mode, used by the history feature and by
// Siri / Shortcuts to route intents to a specific view.
enum SolverModeType: String, Codable, CaseIterable, Hashable, Identifiable {
    case quadratic
    case linearSystem
    case fractional
    case free
    case factorization
    case statistics
    case diophantine

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .quadratic:     return "一元二次方程"
        case .linearSystem:  return "二元一次方程"
        case .fractional:    return "分式方程"
        case .free:          return "自由模式"
        case .factorization: return "因式分解"
        case .statistics:    return "统计工具"
        case .diophantine:   return "不定方程"
        }
    }

    var symbol: String {
        switch self {
        case .quadratic:     return "x.squareroot"
        case .linearSystem:  return "number.square"
        case .fractional:    return "divide.circle"
        case .free:          return "keyboard"
        case .factorization: return "function"
        case .statistics:    return "chart.bar"
        case .diophantine:   return "questionmark.circle"
        }
    }

    var tint: Color {
        switch self {
        case .quadratic:     return .blue
        case .linearSystem:  return .purple
        case .fractional:    return .teal
        case .free:          return .indigo
        case .factorization: return .orange
        case .statistics:    return .pink
        case .diophantine:   return .mint
        }
    }
}

// MARK: - History entry
// One snapshot of a solve. Persisted to UserDefaults via HistoryStore.
struct HistoryEntry: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    let mode: SolverModeType
    let timestamp: Date
    let summary: String       // 简短描述,如 "x²-5x+6=0 → x=2, x=3"
    let resultText: String    // 详细结果文本
    let isSuccess: Bool
    let inputs: [String: String]  // 原始输入参数,key 由各模式约定

    init(
        id: UUID = UUID(),
        mode: SolverModeType,
        timestamp: Date = Date(),
        summary: String,
        resultText: String,
        isSuccess: Bool,
        inputs: [String: String] = [:]
    ) {
        self.id = id
        self.mode = mode
        self.timestamp = timestamp
        self.summary = summary
        self.resultText = resultText
        self.isSuccess = isSuccess
        self.inputs = inputs
    }
}
