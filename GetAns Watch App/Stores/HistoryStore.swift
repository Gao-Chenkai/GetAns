import Foundation
import SwiftUI
import Combine
import WidgetKit

// MARK: - HistoryStore
// Lightweight on-device history. Persists to UserDefaults as JSON. The store is
// a singleton because it's shared by:
//   1. Each solving ViewModel (writes after a successful or failed solve)
//   2. HistoryView (reads for display)
//   3. App Intents (read-only access for "最近一次求解" phrases)
//   4. The watch-face widget (reads the latest snapshot via the App Group)
@MainActor
final class HistoryStore: ObservableObject {
    static let shared = HistoryStore()

    @Published private(set) var entries: [HistoryEntry] = []

    private let storageKey = "GetAns.history.v1"
    private let maxEntries = 50
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        load()
    }

    func add(_ entry: HistoryEntry) {
        entries.insert(entry, at: 0)
        if entries.count > maxEntries {
            entries = Array(entries.prefix(maxEntries))
        }
        save()

        // Mirror the latest successful solve to the App Group so the
        // watch-face widget can show it. Failed solves don't update the
        // widget — the user has no result to glance at.
        if entry.isSuccess {
            let snapshot = LastSolveSnapshot(
                timestamp: entry.timestamp,
                modeLabel: entry.mode.displayName,
                modeRaw: entry.mode.rawValue,
                resultText: widgetResultText(for: entry),
                symbolName: entry.mode.symbol
            )
            SharedStore.write(snapshot)
            // Nudge WidgetKit so the change shows up on the next minute
            // boundary instead of after the 15-minute refresh window.
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// The "result" half of `summary` (split on the first "→" / "->" arrow).
    /// We deliberately keep this simple and ignore `resultText` because the
    /// latter is often multi-line and overflows the small complication UI.
    private func widgetResultText(for entry: HistoryEntry) -> String {
        let separators = ["→", "->"]
        for sep in separators {
            if let range = entry.summary.range(of: sep) {
                return String(entry.summary[range.upperBound...])
                    .trimmingCharacters(in: .whitespaces)
            }
        }
        return entry.summary
    }

    func remove(_ id: UUID) {
        entries.removeAll { $0.id == id }
        save()
    }

    func clear() {
        entries = []
        save()
    }

    var mostRecent: HistoryEntry? { entries.first }

    // MARK: - Persistence
    private func load() {
        guard let data = userDefaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([HistoryEntry].self, from: data) else {
            return
        }
        entries = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        userDefaults.set(data, forKey: storageKey)
    }
}

// MARK: - History summary builders
// Each ViewModel calls one of these after solve() to produce a HistoryEntry.
// Centralising the formatting here keeps the ViewModels short and consistent.
enum HistorySnapshot {
    static func quadratic(a: String, b: String, c: String, sol: QuadraticSolution) -> HistoryEntry {
        let summary: String
        if let x1 = sol.x1, let x2 = sol.x2 {
            if x1 == x2 {
                summary = String(format: "x²方程 → x = %.4f", x1)
            } else {
                summary = String(format: "x²方程 → x₁=%.4f, x₂=%.4f", x1, x2)
            }
        } else {
            summary = "x²方程 → 无实根"
        }
        return HistoryEntry(
            mode: .quadratic,
            summary: summary,
            resultText: sol.description,
            isSuccess: sol.x1 != nil,
            inputs: ["a": a, "b": b, "c": c]
        )
    }

    static func linearSystem(
        a1: String, b1: String, c1: String,
        a2: String, b2: String, c2: String,
        sol: LinearSystemSolution
    ) -> HistoryEntry {
        let summary: String
        if let x = sol.x, let y = sol.y {
            summary = String(format: "方程组 → x=%.4f, y=%.4f", x, y)
        } else {
            summary = "方程组 → \(sol.description)"
        }
        return HistoryEntry(
            mode: .linearSystem,
            summary: summary,
            resultText: sol.description,
            isSuccess: sol.x != nil,
            inputs: ["a₁": a1, "b₁": b1, "c₁": c1,
                     "a₂": a2, "b₂": b2, "c₂": c2]
        )
    }

    static func fractional(a: String, b: String, d: String, c: String, sol: FractionalSolution) -> HistoryEntry {
        let summary: String
        if let x = sol.x, sol.isValid {
            summary = String(format: "分式方程 → x = %.4f", x)
        } else {
            summary = "分式方程 → \(sol.description)"
        }
        return HistoryEntry(
            mode: .fractional,
            summary: summary,
            resultText: sol.description,
            isSuccess: sol.isValid,
            inputs: ["a": a, "b": b, "d": d, "c": c]
        )
    }

    static func free(left: String, right: String, variables: String, sol: FreeModeResult) -> HistoryEntry {
        let summary: String
        if sol.success {
            let joined = zip(sol.values.indices, sol.values)
                .map { "v\($0.0 + 1)=\($0.1.display)" }
                .joined(separator: ", ")
            summary = "自由模式 → \(joined)"
        } else {
            summary = "自由模式 → \(sol.description)"
        }
        return HistoryEntry(
            mode: .free,
            summary: summary,
            resultText: sol.description,
            isSuccess: sol.success,
            inputs: ["左": left, "右": right, "未知数": variables]
        )
    }

    static func factorization(input: String, factors: [String]) -> HistoryEntry {
        let summary = factors.isEmpty
            ? "因式分解 → 失败"
            : "因式分解 → \(factors.first ?? "")"
        return HistoryEntry(
            mode: .factorization,
            summary: summary,
            resultText: factors.joined(separator: " × "),
            isSuccess: !factors.isEmpty,
            inputs: ["多项式": input]
        )
    }

    static func statistics(input: String, dataset: ColumnarDataset) -> HistoryEntry {
        let summary = "统计 n=\(dataset.rowCount) × \(dataset.columnCount)列"
        return HistoryEntry(
            mode: .statistics,
            summary: summary,
            resultText: datasetSummaryText(dataset),
            isSuccess: dataset.rowCount > 0,
            inputs: ["数据": input]
        )
    }

    static func diophantine(a: String, b: String, c: String, solType: String, sol: DiophantineSolution) -> HistoryEntry {
        let summary: String
        if sol.hasSolution {
            summary = "不定方程 → 有解"
        } else {
            summary = "不定方程 → \(sol.description)"
        }
        return HistoryEntry(
            mode: .diophantine,
            summary: summary,
            resultText: sol.description,
            isSuccess: sol.hasSolution,
            inputs: ["a": a, "b": b, "c": c, "类型": solType]
        )
    }

    private static func datasetSummaryText(_ ds: ColumnarDataset) -> String {
        guard ds.rowCount > 0 else { return "无数据" }
        var lines: [String] = ["n = \(ds.rowCount) 行 × \(ds.columnCount) 列"]
        for (i, name) in ds.columnNames.enumerated() {
            let r = StatisticsSolver.compute(ds.column(i))
            let meanStr = r.mean.map { String(format: "%.4f", $0) } ?? "—"
            let stdStr = r.std.map { String(format: "%.4f", $0) } ?? "—"
            lines.append("\(name): 均值=\(meanStr), 标准差=\(stdStr)")
        }
        return lines.joined(separator: "\n")
    }
}
