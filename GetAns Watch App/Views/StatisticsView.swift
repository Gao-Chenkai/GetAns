import SwiftUI

// MARK: - Statistics view
// Multi-column statistics with a true table input: column count, column
// names, and one TextField per cell. This avoids the multi-line free-text
// approach, which was painful on watchOS — every cell now has its own
// full-screen edit sheet.
//
// Two analysis modes:
//   - 统计 (summary):   one card per column with the full descriptive stats
//   - 频数 (frequency): one column at a time, with a histogram and a table
//                        that shows count, relative frequency, and cumulative.
struct StatisticsView: View {
    @StateObject private var vm = StatisticsViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.m) {
                DSFormula(text: "x₁, x₂, …  ×  k 列")

                columnConfigCard
                dataTableCard
                rowControlRow
                actionRow

                if let err = vm.errorMessage {
                    DSStatusBanner(text: err, style: .error)
                }

                if let ds = vm.dataset {
                    datasetInfo(ds)
                    modePicker
                    switch vm.analysisMode {
                    case .summary:
                        summarySection(ds)
                    case .frequency:
                        frequencySection(ds)
                    }
                }
            }
            .padding(.horizontal, DSSpacing.s)
            .padding(.bottom, DSSpacing.m)
        }
        .navigationTitle("统计工具")
    }

    // MARK: - Column configuration
    @ViewBuilder
    private var columnConfigCard: some View {
        DSSectionHeader(title: "列设置", symbol: "tablecells.badge.ellipsis")
        DSCard(padding: DSSpacing.s) {
            VStack(alignment: .leading, spacing: DSSpacing.s) {
                columnCountRow
                if vm.columnCount > 0 {
                    Divider().background(Color.white.opacity(0.08))
                    columnNameFields
                }
            }
        }
    }

    @ViewBuilder
    private var columnCountRow: some View {
        HStack(spacing: DSSpacing.s) {
            Text("列数")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            stepperButton(symbol: "minus") {
                Haptic.tap()
                vm.setColumnCount(vm.columnCount - 1)
            }
            .disabled(vm.columnCount <= StatisticsViewModel.minColumns)

            Text("\(vm.columnCount)")
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .foregroundStyle(.primary)
                .frame(minWidth: 22)

            stepperButton(symbol: "plus") {
                Haptic.tap()
                vm.setColumnCount(vm.columnCount + 1)
            }
            .disabled(vm.columnCount >= StatisticsViewModel.maxColumns)
        }
    }

    @ViewBuilder
    private var columnNameFields: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("列名(可留空)")
                .font(.caption2)
                .foregroundStyle(.secondary)
            ForEach(0..<vm.columnCount, id: \.self) { i in
                TextField("列 \(i + 1)", text: Binding(
                    get: { vm.columnNames.indices.contains(i) ? vm.columnNames[i] : "" },
                    set: { vm.setColumnName($0, at: i) }
                ))
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.primary)
                .textFieldStyle(.plain)
                .padding(.horizontal, DSSpacing.s)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: DSCorner.key, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DSCorner.key, style: .continuous)
                        .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                )
            }
        }
    }

    // MARK: - Data table
    @ViewBuilder
    private var dataTableCard: some View {
        DSSectionHeader(title: "数据表", symbol: "tablecells.fill")
        DSCard(padding: DSSpacing.s) {
            VStack(spacing: 4) {
                tableHeader
                ForEach(0..<vm.cells.count, id: \.self) { row in
                    dataRow(index: row)
                }
            }
        }
    }

    @ViewBuilder
    private var tableHeader: some View {
        HStack(spacing: 4) {
            Text("#")
                .font(.system(.caption2, design: .monospaced).weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 18, alignment: .trailing)
            ForEach(0..<vm.columnCount, id: \.self) { col in
                Text(headerLabel(col))
                    .font(.system(.caption2, design: .monospaced).weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 2)
    }

    private func headerLabel(_ col: Int) -> String {
        guard vm.columnNames.indices.contains(col) else { return "列 \(col + 1)" }
        let name = vm.columnNames[col].trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? "列 \(col + 1)" : name
    }

    @ViewBuilder
    private func dataRow(index row: Int) -> some View {
        HStack(spacing: 4) {
            Text("\(row + 1)")
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(.secondary)
                .frame(width: 18, alignment: .trailing)
            ForEach(0..<vm.columnCount, id: \.self) { col in
                TextField("", text: cellBinding(row: row, col: col))
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.primary)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: DSCorner.key, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: DSCorner.key, style: .continuous)
                            .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                    )
                    .frame(maxWidth: .infinity)
            }
        }
    }

    /// Custom binding so writes into the 2-D cells matrix go through the
    /// @Published setter (SwiftUI's projected value can't reach a subscript of
    /// a value-type array stored in a property wrapper).
    private func cellBinding(row: Int, col: Int) -> Binding<String> {
        Binding(
            get: {
                guard vm.cells.indices.contains(row) else { return "" }
                let r = vm.cells[row]
                return r.indices.contains(col) ? r[col] : ""
            },
            set: { new in
                guard vm.cells.indices.contains(row) else { return }
                guard vm.cells[row].indices.contains(col) else { return }
                if vm.cells[row][col] != new {
                    vm.cells[row][col] = new
                }
            }
        )
    }

    // MARK: - Row + action controls
    @ViewBuilder
    private var rowControlRow: some View {
        HStack(spacing: DSSpacing.s) {
            SecondaryActionButton(
                title: "+ 行",
                symbol: "plus.rectangle.on.rectangle",
                action: { Haptic.tap(); vm.addRow() }
            )
            SecondaryActionButton(
                title: "− 行",
                symbol: "minus.rectangle",
                action: { Haptic.tap(); vm.removeLastRow() }
            )
            .disabled(vm.cells.count <= 1)
        }
    }

    @ViewBuilder
    private var actionRow: some View {
        HStack(spacing: DSSpacing.s) {
            SecondaryActionButton(
                title: "示例",
                symbol: "wand.and.stars",
                action: { vm.useExample() }
            )
            SecondaryActionButton(
                title: "清空",
                symbol: "trash",
                action: { vm.clear() }
            )
            DSSolveButton(title: "求解", action: { vm.solve() })
        }
        .padding(.top, DSSpacing.xs)
    }

    // MARK: - Dataset overview
    @ViewBuilder
    private func datasetInfo(_ ds: ColumnarDataset) -> some View {
        DSStatusBanner(
            text: "已解析 \(ds.rowCount) 行 × \(ds.columnCount) 列 (\(ds.columnNames.joined(separator: ", ")))",
            style: .info
        )
    }

    // MARK: - Mode + chart pickers
    @ViewBuilder
    private var modePicker: some View {
        DSSectionHeader(title: "分析模式", symbol: "slider.horizontal.below.rectangle")
        DSCard(padding: DSSpacing.s) {
            HStack(spacing: 5) {
                ForEach(StatisticsAnalysisMode.allCases) { mode in
                    ModeToggle(
                        title: mode.label,
                        icon: mode.symbol,
                        isActive: vm.analysisMode == mode
                    ) {
                        Haptic.tap()
                        vm.setMode(mode)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var chartKindPicker: some View {
        DSSectionHeader(title: "图表", symbol: "chart.line.uptrend.xyaxis")
        DSCard(padding: DSSpacing.s) {
            HStack(spacing: 5) {
                ForEach(StatisticsChartKind.allCases) { kind in
                    ModeToggle(
                        title: kind.label,
                        icon: kind.symbol,
                        isActive: vm.chartKind == kind
                    ) {
                        Haptic.tap()
                        vm.chartKind = kind
                    }
                }
            }
        }
    }

    // MARK: - Summary section
    @ViewBuilder
    private func summarySection(_ ds: ColumnarDataset) -> some View {
        // Column selector (which series the chart is showing)
        if ds.columnCount > 1 {
            DSSectionHeader(title: "选择列", symbol: "rectangle.split.3x1")
            DSCard(padding: DSSpacing.s) {
                HStack(spacing: 4) {
                    ForEach(0..<ds.columnCount, id: \.self) { i in
                        ColumnChip(
                            label: ds.columnNames[i],
                            isActive: vm.selectedColumn == i
                        ) {
                            Haptic.tap()
                            vm.selectColumn(i)
                        }
                    }
                }
            }
        }

        chartKindPicker

        let values = ds.column(vm.selectedColumn)
        chartArea(values: values)

        ForEach(0..<ds.columnCount, id: \.self) { i in
            columnSummaryCard(name: ds.columnNames[i], result: vm.summaries[i])
        }
    }

    @ViewBuilder
    private func chartArea(values: [Double]) -> some View {
        DSSectionHeader(title: "分布图", symbol: "chart.bar.xaxis")
        DSCard(padding: DSSpacing.s) {
            if values.isEmpty {
                Text("无数据")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 110)
            } else {
                switch vm.chartKind {
                case .line:
                    BarChartView(
                        points: StatisticsSolver.seriesByIndex(values),
                        color: .accentColor,
                        showValueLabels: false
                    )
                    .frame(height: 120)
                case .bar:
                    BarChartView(
                        points: StatisticsSolver.seriesByIndex(values),
                        color: .accentColor,
                        showValueLabels: true
                    )
                    .frame(height: 120)
                case .histogram:
                    HistogramView(
                        bins: StatisticsSolver.histogramBins(values),
                        color: .accentColor
                    )
                    .frame(height: 120)
                }
            }
        }
    }

    @ViewBuilder
    private func columnSummaryCard(name: String, result r: StatisticsResult) -> some View {
        DSSectionHeader(title: name, symbol: "sum")
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.s) {
                DSResultRow(label: "个数 n", value: "\(r.count)", accent: false)
                if let m = r.mean { DSResultRow(label: "均值 x̄", value: format(m)) }
                if let med = r.median { DSResultRow(label: "中位数", value: format(med)) }
                if !r.mode.isEmpty {
                    HStack(alignment: .firstTextBaseline) {
                        Text("众数")
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer(minLength: 6)
                        Text(r.mode.map { format($0) }.joined(separator: ", "))
                            .font(.system(.callout, design: .monospaced).weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                    }
                }
            }
        }
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.s) {
                if let v = r.variance { DSResultRow(label: "方差 σ²", value: format(v)) }
                if let v = r.std { DSResultRow(label: "标准差 σ", value: format(v)) }
                if let v = r.sampleVariance { DSResultRow(label: "样本方差 s²", value: format(v)) }
                if let v = r.sampleStd { DSResultRow(label: "样本标准差 s", value: format(v)) }
                if let mn = r.min, let mx = r.max, let rg = r.range {
                    Divider().background(Color.white.opacity(0.08))
                    DSResultRow(label: "min / max", value: "\(format(mn)) / \(format(mx))", accent: false)
                    DSResultRow(label: "极差", value: format(rg), accent: false)
                }
            }
        }
    }

    // MARK: - Frequency section
    @ViewBuilder
    private func frequencySection(_ ds: ColumnarDataset) -> some View {
        if ds.columnCount > 1 {
            DSSectionHeader(title: "选择列", symbol: "rectangle.split.3x1")
            DSCard(padding: DSSpacing.s) {
                HStack(spacing: 4) {
                    ForEach(0..<ds.columnCount, id: \.self) { i in
                        ColumnChip(
                            label: ds.columnNames[i],
                            isActive: vm.selectedColumn == i
                        ) {
                            Haptic.tap()
                            vm.selectColumn(i)
                        }
                    }
                }
            }
        }

        if !vm.frequencyBins.isEmpty {
            DSSectionHeader(title: "分布图", symbol: "chart.bar.xaxis")
            DSCard(padding: DSSpacing.s) {
                HistogramView(
                    bins: vm.frequencyBins.map {
                        HistogramBin(start: $0.start, end: $0.end, count: $0.count)
                    },
                    color: .accentColor
                )
                .frame(height: 120)
            }

            DSSectionHeader(title: "频数表", symbol: "tablecells")
            DSCard(padding: DSSpacing.xs) {
                VStack(spacing: 0) {
                    headerRow
                    ForEach(Array(vm.frequencyBins.enumerated()), id: \.offset) { _, b in
                        binRow(b)
                    }
                }
            }
        } else {
            DSStatusBanner(text: "选中列无有效数据", style: .warning)
        }
    }

    private var headerRow: some View {
        HStack(spacing: 0) {
            tableCell(text: "区间", weight: .semibold, alignment: .leading, color: .secondary)
            tableCell(text: "频数", weight: .semibold, alignment: .trailing, color: .secondary)
            tableCell(text: "频率", weight: .semibold, alignment: .trailing, color: .secondary)
            tableCell(text: "累积", weight: .semibold, alignment: .trailing, color: .secondary)
        }
        .padding(.vertical, 3)
        .background(Color.white.opacity(0.05))
    }

    @ViewBuilder
    private func binRow(_ b: FrequencyBin) -> some View {
        HStack(spacing: 0) {
            tableCell(text: b.label, weight: .regular, alignment: .leading, color: .primary)
            tableCell(text: "\(b.count)", weight: .semibold, alignment: .trailing, color: .primary)
            tableCell(text: formatPercent(b.relative), weight: .regular, alignment: .trailing, color: .primary)
            tableCell(text: "\(b.cumulative) (\(formatPercent(b.cumulativeRel)))",
                      weight: .regular, alignment: .trailing, color: .secondary)
        }
        .padding(.vertical, 2)
    }

    private func tableCell(text: String,
                           weight: Font.Weight,
                           alignment: Alignment,
                           color: Color) -> some View {
        Text(text)
            .font(.system(.caption2, design: .monospaced).weight(weight))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, alignment: alignment)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    // MARK: - Helpers
    @ViewBuilder
    private func stepperButton(symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .frame(width: 26, height: 26)
                .background(
                    Circle().fill(Color.white.opacity(0.08))
                )
                .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }

    private func format(_ v: Double) -> String {
        if abs(v) < 1e-4 || abs(v) >= 1e6 {
            return String(format: "%.4g", v)
        }
        return String(format: "%.4f", v)
    }

    private func formatPercent(_ v: Double) -> String {
        if v >= 0.9999 { return "100%" }
        return String(format: "%.1f%%", v * 100)
    }
}

// MARK: - Secondary action button
private struct SecondaryActionButton: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: {
            Haptic.tap()
            action()
        }) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.caption.weight(.semibold))
                Text(title)
                    .font(.body.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .background(
                RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
            )
            .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Column chip
// Pill button used to pick a column in frequency mode. Stays consistent with
// ModeToggle so the whole screen reads as one design system.
private struct ColumnChip: View {
    let label: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .frame(height: 26)
                .background(
                    Capsule().fill(isActive ? Color.accentColor : Color.white.opacity(0.08))
                )
                .foregroundStyle(isActive ? .white : .primary.opacity(0.8))
                .overlay(
                    Capsule().stroke(isActive ? Color.clear : Color.white.opacity(0.08), lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack { StatisticsView() }
}
