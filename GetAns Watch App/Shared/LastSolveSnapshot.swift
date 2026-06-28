import Foundation

// MARK: - Last solve snapshot
// The single piece of state the watch-face widget cares about: a one-line
// summary of the most recent successful solve. The main app writes it to a
// shared App Group container; the widget reads it from there.
//
// Keep the schema tight — every new field is one more thing both targets
// must agree on at decode time.
struct LastSolveSnapshot: Codable, Equatable {
    let timestamp: Date
    let modeLabel: String      // 一元二次 / 自由模式 / 统计工具 …
    let modeRaw: String        // quadratic / free / statistics …(used for deep link)
    let resultText: String     // x = 2, 3 / (x - 2)(x - 3) / n=5 行 …
    let symbolName: String     // SF Symbol for the mode

    /// Used when the widget is shown before the user has solved anything, or
    /// when the App Group container is empty (e.g. fresh install).
    static let placeholder = LastSolveSnapshot(
        timestamp: Date(),
        modeLabel: "示例",
        modeRaw: "quadratic",
        resultText: "x = 2, 3",
        symbolName: "x.squareroot"
    )
}
