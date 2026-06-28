import WidgetKit
import SwiftUI

// MARK: - Timeline entry
struct LastResultEntry: TimelineEntry {
    let date: Date
    let snapshot: LastSolveSnapshot
}

// MARK: - Timeline provider
// Reads the latest snapshot from the App Group on every reload. WidgetKit
// will call `getTimeline` when the user adds the complication, when iOS
// budgets a refresh, and after `WidgetCenter.shared.reloadAllTimelines()`
// is invoked from the app.
struct LastResultProvider: TimelineProvider {
    typealias Entry = LastResultEntry

    func placeholder(in context: Context) -> LastResultEntry {
        LastResultEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context,
                     completion: @escaping (LastResultEntry) -> Void) {
        let snap = SharedStore.read() ?? .placeholder
        completion(LastResultEntry(date: Date(), snapshot: snap))
    }

    func getTimeline(in context: Context,
                     completion: @escaping (Timeline<LastResultEntry>) -> Void) {
        let snap = SharedStore.read() ?? .placeholder
        let entry = LastResultEntry(date: Date(), snapshot: snap)
        // Refresh at most every 15 minutes — the snapshot only changes when
        // the user finishes a solve, but we can't subscribe to that from
        // here, so a periodic poll is the simplest correct approach.
        let next = Calendar.current
            .date(byAdding: .minute, value: 15, to: Date())
            ?? Date().addingTimeInterval(900)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - Mode tint
// Matches the `tint` colors used by `SolverModeRow` / `NavCard` in the
// watch app's home screen (see ContentView.swift). We replicate the
// per-mode palette here so the complication can render the same tinted
// circle + symbol the user sees when they open the app.
enum ModeTint {
    static func forMode(_ modeRaw: String) -> Color {
        switch modeRaw {
        case "quadratic":     return .blue
        case "linearSystem":  return .purple
        case "fractional":    return .teal
        case "free":          return .indigo
        case "factorization": return .orange
        case "statistics":    return .pink
        default:              return .gray
        }
    }
}

// MARK: - Widget configuration
struct LastResultWidget: Widget {
    let kind: String = "LastResultWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LastResultProvider()) { entry in
            LastResultWidgetView(entry: entry)
                .widgetURL(deepLink(for: entry.snapshot))
        }
        .configurationDisplayName("上次求解")
        .description("在表盘上查看最近一次方程求解结果。")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCorner
        ])
    }

    private func deepLink(for snapshot: LastSolveSnapshot) -> URL? {
        URL(string: "getans://\(snapshot.modeRaw)")
    }
}

// MARK: - View
struct LastResultWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: LastResultEntry

    private var tint: Color {
        ModeTint.forMode(entry.snapshot.modeRaw)
    }

    var body: some View {
        switch family {
        case .accessoryCircular:  circularView
        case .accessoryRectangular: rectangularView
        case .accessoryInline:    inlineView
        case .accessoryCorner:    cornerView
        default:                  Text(entry.snapshot.resultText)
        }
    }

    // MARK: Circular — fills the full 48pt slot with tinted circle + symbol.
    private var circularView: some View {
        ZStack {
            Circle().fill(tint.opacity(0.18))
            Image(systemName: entry.snapshot.symbolName)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Rectangular — tinted circle icon on the left, mode + result
    // on the right. Mirrors the SolverModeRow layout.
    private var rectangularView: some View {
        HStack(alignment: .center, spacing: 6) {
            ZStack {
                Circle().fill(tint.opacity(0.18))
                Image(systemName: entry.snapshot.symbolName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.snapshot.modeLabel)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.primary.opacity(0.85))
                    .lineLimit(1)
                Text(entry.snapshot.resultText)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Inline — small tinted circle + result, single tight line.
    private var inlineView: some View {
        HStack(spacing: 4) {
            ZStack {
                Circle().fill(tint.opacity(0.18))
                Image(systemName: entry.snapshot.symbolName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 18, height: 18)
            Text("\(entry.snapshot.modeLabel) · \(entry.snapshot.resultText)")
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
        }
    }

    // MARK: Corner — the SF Symbol on a tinted circle, curved along the
    // corner.
    private var cornerView: some View {
        ZStack {
            Circle().fill(tint.opacity(0.18))
            Image(systemName: entry.snapshot.symbolName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(width: 28, height: 28)
        .widgetCurvesContent()
    }
}

// MARK: - Previews
#Preview(as: .accessoryRectangular) {
    LastResultWidget()
} timeline: {
    LastResultEntry(date: Date(), snapshot: .placeholder)
    LastResultEntry(
        date: Date(),
        snapshot: LastSolveSnapshot(
            timestamp: Date(),
            modeLabel: "统计工具",
            modeRaw: "statistics",
            resultText: "n = 5 行 × 2 列",
            symbolName: "chart.bar"
        )
    )
}

#Preview(as: .accessoryCircular) {
    LastResultWidget()
} timeline: {
    LastResultEntry(date: Date(), snapshot: .placeholder)
}

#Preview(as: .accessoryInline) {
    LastResultWidget()
} timeline: {
    LastResultEntry(date: Date(), snapshot: .placeholder)
}

// MARK: - Quick launch widget
// A static, fixed-function widget: tapping it opens a specific solver
// mode (e.g. quadratic). One widget per mode — they each get their own
// `kind` so the system shows them as separate entries in the widget
// picker.
struct QuickLaunchEntry: TimelineEntry {
    let date: Date
}

struct QuickLaunchProvider: TimelineProvider {
    typealias Entry = QuickLaunchEntry

    func placeholder(in context: Context) -> QuickLaunchEntry {
        QuickLaunchEntry(date: Date())
    }

    func getSnapshot(in context: Context,
                     completion: @escaping (QuickLaunchEntry) -> Void) {
        completion(QuickLaunchEntry(date: Date()))
    }

    func getTimeline(in context: Context,
                     completion: @escaping (Timeline<QuickLaunchEntry>) -> Void) {
        // The content is fully static — one entry is enough, and the
        // system can decide when to re-render. Refresh hourly just in
        // case the system prunes long-lived static timelines.
        let next = Date().addingTimeInterval(3600)
        completion(Timeline(entries: [QuickLaunchEntry(date: Date())],
                            policy: .after(next)))
    }
}

struct QuickLaunchWidget: Widget {
    let kind: String
    let modeRaw: String
    let modeLabel: String
    let symbolName: String
    let displayName: String
    let widgetDescription: String

    // The `Widget` protocol declares `@MainActor init()`. Swift only
    // synthesises one of either `init()` or the memberwise init per
    // struct, so we write both by hand.
    init() {
        self.init(
            kind: "QuickLaunch.quadratic",
            modeRaw: "quadratic",
            modeLabel: "一元二次",
            symbolName: "x.squareroot",
            displayName: "快速启动 · 一元二次",
            widgetDescription: "点击直接进入一元二次方程模式。"
        )
    }

    init(kind: String,
         modeRaw: String,
         modeLabel: String,
         symbolName: String,
         displayName: String,
         widgetDescription: String) {
        self.kind = kind
        self.modeRaw = modeRaw
        self.modeLabel = modeLabel
        self.symbolName = symbolName
        self.displayName = displayName
        self.widgetDescription = widgetDescription
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuickLaunchProvider()) { _ in
            QuickLaunchWidgetView(
                modeRaw: modeRaw,
                modeLabel: modeLabel,
                symbolName: symbolName
            )
            .widgetURL(URL(string: "getans://\(modeRaw)"))
        }
        // Display name must be a string literal — interpolation gets
        // parsed as a format string and crashes chronod's
        // `getAllCurrentDescriptors` call.
        .configurationDisplayName(displayName)
        .description(widgetDescription)
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

struct QuickLaunchWidgetView: View {
    @Environment(\.widgetFamily) var family
    let modeRaw: String
    let modeLabel: String
    let symbolName: String

    private var tint: Color { ModeTint.forMode(modeRaw) }

    var body: some View {
        switch family {
        case .accessoryCircular:    circularView
        case .accessoryRectangular: rectangularView
        case .accessoryInline:      inlineView
        default:                    circularView
        }
    }

    private var circularView: some View {
        ZStack {
            Circle().fill(tint.opacity(0.18))
            Image(systemName: symbolName)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var rectangularView: some View {
        HStack(alignment: .center, spacing: 6) {
            ZStack {
                Circle().fill(tint.opacity(0.18))
                Image(systemName: symbolName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 30, height: 30)
            Text(modeLabel)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inlineView: some View {
        HStack(spacing: 4) {
            ZStack {
                Circle().fill(tint.opacity(0.18))
                Image(systemName: symbolName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 18, height: 18)
            Text(modeLabel)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
        }
    }
}
