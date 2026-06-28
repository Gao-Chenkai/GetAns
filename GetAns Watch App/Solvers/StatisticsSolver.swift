import Foundation

// MARK: - StatisticsResult
// A snapshot of all common descriptive statistics computed from a number
// series. All numeric properties are optional so a single `n` (count) and
// zero values can still be rendered when other measures are undefined.
struct StatisticsResult: Equatable {
    let count: Int            // 数据个数 n
    let mean: Double?         // 均值
    let median: Double?       // 中位数
    let mode: [Double]        // 众数(可能 0/1/多个)
    let variance: Double?     // 总体方差 σ² = Σ(x-μ)² / n
    let sampleVariance: Double?  // 样本方差 s² = Σ(x-x̄)² / (n-1)
    let std: Double?          // 总体标准差
    let sampleStd: Double?    // 样本标准差
    let min: Double?
    let max: Double?
    let range: Double?        // 极差 = max - min
}

// MARK: - ColumnarDataset
// A column-oriented data table. `columnNames` is what the user typed in the
// header (or "列 N" placeholders). `rows[i][j]` is the value in row i, col j.
// Length must be uniform per row — `parseColumnar` rejects ragged input.
struct ColumnarDataset: Equatable {
    let columnNames: [String]
    let rows: [[Double]]

    var columnCount: Int { columnNames.count }
    var rowCount: Int { rows.count }

    /// All values in column `i`, in row order.
    func column(_ i: Int) -> [Double] {
        rows.map { $0.indices.contains(i) ? $0[i] : 0 }
    }
}

// MARK: - FrequencyBin
// One bin in a frequency / relative-frequency / cumulative-frequency table.
// `count` is the raw integer tally; the other two are derived once at
// construction time so the View can pick which to render without re-iterating.
struct FrequencyBin: Equatable {
    let start: Double         // bin 起点(闭)
    let end: Double           // bin 终点(开)
    let count: Int            // 频数
    let relative: Double      // 频率 = count / total
    let cumulative: Int       // 累积频数
    let cumulativeRel: Double // 累积频率

    var midpoint: Double { (start + end) / 2 }
    var label: String { String(format: "[%.3g, %.3g)", start, end) }
}

// MARK: - StatisticsSolver
// Pure functions. No state, no UI. Handles input parsing for comma / space /
// newline separated numbers and computes all of the above in one pass.
enum StatisticsSolver {
    // MARK: Single-series parsing
    /// Splits the input by any non-numeric / non-dot / non-minus / non-e
    /// character, then `Double`-parses each chunk. Returns `nil` if at least
    /// one chunk is non-numeric so the UI can show a precise error.
    static func parse(_ input: String) -> [Double]? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let tokens = trimmed.split(whereSeparator: { ch in
            !(ch.isNumber || ch == "." || ch == "-" || ch == "+" || ch == "e" || ch == "E")
        })
        guard !tokens.isEmpty else { return nil }
        var out: [Double] = []
        out.reserveCapacity(tokens.count)
        for t in tokens {
            let piece = String(t)
            guard piece.count > 1 ||
                  ("0123456789.".contains(piece)) else { return nil }
            guard let v = Double(piece) else { return nil }
            out.append(v)
        }
        return out.isEmpty ? nil : out
    }

    // MARK: Columnar parsing
    /// Parses a column-oriented table. The first non-empty row may be a
    /// header: if any of its tokens fails to parse as `Double`, the whole row
    /// is treated as column names. Lines are tokenized by `,` / `;` /
    /// whitespace. Ragged rows (token count != columnCount) cause `nil` so
    /// the UI can surface a clear "列数不一致" error.
    static func parseColumnar(_ input: String) -> ColumnarDataset? {
        let lines = input
            .split(whereSeparator: { $0 == "\n" || $0 == "\r" })
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty else { return nil }

        func tokens(_ s: String) -> [String] {
            s.split(whereSeparator: { ch in
                ch == "," || ch == ";" || ch.isNewline || ch == "\t" || ch == " "
            })
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        }

        let allTokenRows = lines.map(tokens)
        guard let first = allTokenRows.first, !first.isEmpty else { return nil }

        let firstIsHeader = first.contains { Double($0) == nil }
        let dataRows = firstIsHeader ? Array(allTokenRows.dropFirst()) : allTokenRows

        // Column count = max of (header length, data row lengths), but at
        // least 1.
        let dataWidths = dataRows.map { $0.count }
        let maxDataWidth = dataWidths.max() ?? 0
        let columnCount = max(first.count, maxDataWidth)
        guard columnCount > 0, !dataRows.isEmpty else { return nil }

        // Every data row must be exactly columnCount tokens. Mixed-width
        // tables are rejected so we don't silently inject zeros.
        for row in dataRows where row.count != columnCount {
            return nil
        }

        let columnNames: [String] = firstIsHeader
            ? (0..<columnCount).map { i in
                i < first.count ? first[i] : "列 \(i + 1)"
            }
            : (1...columnCount).map { "列 \($0)" }

        let rows: [[Double]] = dataRows.map { row in
            row.compactMap { Double($0) }
        }

        return ColumnarDataset(columnNames: columnNames, rows: rows)
    }

    // MARK: Compute
    static func compute(_ values: [Double]) -> StatisticsResult {
        let n = values.count
        guard n > 0 else {
            return StatisticsResult(
                count: 0, mean: nil, median: nil, mode: [],
                variance: nil, sampleVariance: nil,
                std: nil, sampleStd: nil,
                min: nil, max: nil, range: nil
            )
        }

        let sum = values.reduce(0, +)
        let mean = sum / Double(n)
        let sorted = values.sorted()
        let minV = sorted.first!
        let maxV = sorted.last!
        let range = maxV - minV

        let median: Double? = {
            if n % 2 == 1 {
                return sorted[n / 2]
            } else {
                return (sorted[n / 2 - 1] + sorted[n / 2]) / 2
            }
        }()

        let mode: [Double] = {
            var freq: [Double: Int] = [:]
            for v in values { freq[v, default: 0] += 1 }
            guard let top = freq.values.max() else { return [] }
            if top <= 1 { return [] }
            return freq.filter { $0.value == top }.keys.sorted()
        }()

        let sq: Double = values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
        let popVar = sq / Double(n)
        let sampleVar: Double? = n > 1 ? sq / Double(n - 1) : nil

        return StatisticsResult(
            count: n,
            mean: mean,
            median: median,
            mode: mode,
            variance: popVar,
            sampleVariance: sampleVar,
            std: Foundation.sqrt(popVar),
            sampleStd: sampleVar.map { Foundation.sqrt($0) },
            min: minV,
            max: maxV,
            range: range
        )
    }

    // MARK: Chart series
    static func seriesByIndex(_ values: [Double]) -> [ChartPoint] {
        values.enumerated().map { ChartPoint(x: Double($0.offset), y: $0.element) }
    }

    /// Sturges' rule: `bins = ceil(log2(n) + 1)`, with at least 1 bin and a
    /// sensible cap so a tiny series doesn't produce one massive bar.
    static func histogramBins(_ values: [Double]) -> [HistogramBin] {
        guard !values.isEmpty else { return [] }
        let n = values.count
        let rawK = Int(Foundation.ceil(Foundation.log2(Double(n)) + 1))
        let k = max(1, min(rawK, 12))
        let lo = values.min()!
        let hi = values.max()!
        let range = hi - lo
        guard range > 0 else {
            return [HistogramBin(start: lo, end: hi, count: n)]
        }
        let width = range / Double(k)
        var counts = Array(repeating: 0, count: k)
        for v in values {
            var idx = Int((v - lo) / width)
            if idx >= k { idx = k - 1 }
            if idx < 0 { idx = 0 }
            counts[idx] += 1
        }
        return (0..<k).map {
            HistogramBin(
                start: lo + Double($0) * width,
                end: lo + Double($0 + 1) * width,
                count: counts[$0]
            )
        }
    }

    // MARK: Frequency table
    /// Wraps `histogramBins` and decorates each bin with its frequency,
    /// cumulative count, and cumulative relative frequency. The total here
    /// is the value count fed in, which is what the user expects even if
    /// duplicates exist.
    static func frequency(_ values: [Double]) -> [FrequencyBin] {
        let bins = histogramBins(values)
        let total = values.count
        var cum = 0
        var cumRel = 0.0
        return bins.map { b in
            cum += b.count
            let rel = total > 0 ? Double(b.count) / Double(total) : 0
            cumRel += rel
            return FrequencyBin(
                start: b.start,
                end: b.end,
                count: b.count,
                relative: rel,
                cumulative: cum,
                cumulativeRel: cumRel
            )
        }
    }
}

// MARK: - HistogramBin
// Equal-width frequency bin: a half-open [start, end) range and the number of
// values that fell into it.
struct HistogramBin: Equatable {
    let start: Double
    let end: Double
    let count: Int

    var midpoint: Double { (start + end) / 2 }
    var label: String { String(format: "[%.2g, %.2g)", start, end) }
}
