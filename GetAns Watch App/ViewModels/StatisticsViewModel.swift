import Foundation
import SwiftUI
import Combine

// MARK: - Chart kind
enum StatisticsChartKind: String, CaseIterable, Identifiable, Hashable {
    case line, bar, histogram

    var id: String { rawValue }

    var label: String {
        switch self {
        case .line:      return "折线"
        case .bar:       return "柱状"
        case .histogram: return "直方"
        }
    }

    var symbol: String {
        switch self {
        case .line:      return "waveform.path"
        case .bar:       return "chart.bar.fill"
        case .histogram: return "chart.bar.xaxis"
        }
    }
}

// MARK: - Analysis mode
enum StatisticsAnalysisMode: String, CaseIterable, Identifiable, Hashable {
    case summary
    case frequency

    var id: String { rawValue }

    var label: String {
        switch self {
        case .summary:   return "统计"
        case .frequency: return "频数"
        }
    }

    var symbol: String {
        switch self {
        case .summary:   return "sum"
        case .frequency: return "chart.bar.xaxis"
        }
    }
}

// MARK: - StatisticsViewModel
// Owns the input as a 2-D table (`cells[row][col]`) plus the parsed
// `ColumnarDataset` and derived results. The View never touches a free-form
// text buffer — every cell is its own TextField, so watchOS's full-screen
// edit sheet targets exactly one cell at a time.
@MainActor
final class StatisticsViewModel: ObservableObject {
    static let minColumns = 1
    static let maxColumns = 5

    @Published var columnCount: Int = 2
    @Published var columnNames: [String] = []
    @Published var cells: [[String]] = []

    @Published var dataset: ColumnarDataset? = nil
    @Published var errorMessage: String? = nil
    @Published var analysisMode: StatisticsAnalysisMode = .summary
    @Published var selectedColumn: Int = 0
    @Published var chartKind: StatisticsChartKind = .line

    @Published private(set) var summaries: [StatisticsResult] = []
    @Published private(set) var frequencyBins: [FrequencyBin] = []

    init() {
        // Seed with a small empty 2-column table.
        setColumnCount(2)
        cells = [
            Array(repeating: "", count: 2),
            Array(repeating: "", count: 2),
            Array(repeating: "", count: 2)
        ]
    }

    // MARK: - Column / row control
    func setColumnCount(_ n: Int) {
        let clamped = max(Self.minColumns, min(Self.maxColumns, n))
        guard clamped != columnCount else { return }
        columnCount = clamped
        if columnNames.count < clamped {
            columnNames.append(contentsOf: (columnNames.count..<clamped).map { "列 \($0 + 1)" })
        } else {
            columnNames = Array(columnNames.prefix(clamped))
        }
        cells = cells.map { row in
            row.count < clamped
                ? row + Array(repeating: "", count: clamped - row.count)
                : Array(row.prefix(clamped))
        }
        if cells.isEmpty {
            cells = [Array(repeating: "", count: clamped)]
        }
    }

    func setColumnName(_ name: String, at index: Int) {
        guard columnNames.indices.contains(index) else { return }
        columnNames[index] = name
    }

    func addRow() {
        cells.append(Array(repeating: "", count: columnCount))
    }

    func removeLastRow() {
        guard cells.count > 1 else { return }
        cells.removeLast()
    }

    // MARK: - Solve
    func solve() {
        // Drop rows that are completely empty.
        let nonEmpty = cells.filter { row in
            row.contains { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        }
        guard !nonEmpty.isEmpty else {
            errorMessage = "请输入数据"
            dataset = nil
            summaries = []
            frequencyBins = []
            return
        }

        // Every kept row must be exactly columnCount numeric cells. This
        // matches the columnar parser's contract.
        var parsed: [[Double]] = []
        for row in nonEmpty {
            let values: [Double?] = row.map {
                Double($0.trimmingCharacters(in: .whitespaces))
            }
            if values.contains(where: { $0 == nil }) {
                errorMessage = "解析失败:每行所有单元格必须是数字"
                dataset = nil
                return
            }
            let compact = values.compactMap { $0 }
            if compact.count != columnCount {
                errorMessage = "解析失败:每行单元格数应等于列数"
                dataset = nil
                return
            }
            parsed.append(compact)
        }

        let ds = ColumnarDataset(columnNames: columnNames, rows: parsed)
        dataset = ds
        errorMessage = nil
        if selectedColumn >= ds.columnCount {
            selectedColumn = 0
        }
        recomputeDerived()
        HistoryStore.shared.add(
            HistorySnapshot.statistics(input: csvString(ds), dataset: ds)
        )
    }

    // MARK: - Mode / column changes
    func setMode(_ mode: StatisticsAnalysisMode) {
        analysisMode = mode
        recomputeDerived()
    }

    func selectColumn(_ i: Int) {
        guard let ds = dataset, (0..<ds.columnCount).contains(i) else { return }
        selectedColumn = i
        recomputeDerived()
    }

    // MARK: - Helpers
    func clear() {
        cells = [Array(repeating: "", count: columnCount)]
        dataset = nil
        summaries = []
        frequencyBins = []
        errorMessage = nil
    }

    /// Known-answer 3×5 sample — all cells numeric. Picking a small fixed
    /// table also doubles as a smoke test for the input pipeline. Column
    /// names stay human-readable, but every cell is a number because the
    /// solver rejects non-numeric input.
    func useExample() {
        setColumnCount(3)
        columnNames = ["#", "甲班", "乙班"]
        cells = [
            ["1", "85", "78"],
            ["2", "90", "82"],
            ["3", "78", "88"],
            ["4", "92", "75"],
            ["5", "88", "80"]
        ]
        solve()
    }

    // MARK: - Private
    private func recomputeDerived() {
        guard let ds = dataset else { return }
        switch analysisMode {
        case .summary:
            summaries = (0..<ds.columnCount).map { i in
                StatisticsSolver.compute(ds.column(i))
            }
            frequencyBins = []
        case .frequency:
            let values = ds.column(selectedColumn)
            frequencyBins = StatisticsSolver.frequency(values)
        }
    }

    /// Build a CSV snapshot of the dataset for the history entry. We don't
    /// store raw cell strings (which may include partially-typed values) —
    /// only the parsed, committed dataset.
    private func csvString(_ ds: ColumnarDataset) -> String {
        let header = ds.columnNames.joined(separator: ",")
        let body = ds.rows.map { row in
            row.map { String($0) }.joined(separator: ",")
        }.joined(separator: "\n")
        return header + "\n" + body
    }
}
