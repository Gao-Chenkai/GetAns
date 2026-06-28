import SwiftUI

// MARK: - Home screen
// The home screen is the entry point to every solver. We use a List with custom
// rows to keep it dense and scannable on a small watch face. Each row shows a
// tinted symbol, a title, and a short subtitle that previews the formula.
//
// Navigation is driven by `Navigator.shared.path` so that App Intents (Siri /
// Shortcuts) can push pages from outside the UI.
struct ContentView: View {
    @ObservedObject private var navigator = Navigator.shared
    @ObservedObject private var history = HistoryStore.shared

    private let modes: [SolverMode] = [
        SolverMode(title: "一元二次方程", subtitle: "ax² + bx + c = 0",
                   symbol: "x.squareroot", tint: .blue, type: .quadratic),
        SolverMode(title: "二元一次方程", subtitle: "a₁x + b₁y = c₁",
                   symbol: "number.square", tint: .purple, type: .linearSystem),
        SolverMode(title: "分式方程", subtitle: "(ax + b) / (x + d) = c",
                   symbol: "divide.circle", tint: .teal, type: .fractional),
        SolverMode(title: "自由模式", subtitle: "自定义表达式求解",
                   symbol: "keyboard", tint: .indigo, type: .free),
        SolverMode(title: "因式分解", subtitle: "分解多项式",
                   symbol: "function", tint: .orange, type: .factorization),
        SolverMode(title: "统计工具", subtitle: "均值 / 方差 / 中位数",
                   symbol: "chart.bar", tint: .pink, type: .statistics)
        ,
        SolverMode(title: "不定方程", subtitle: "ax + by = c (整数解)",
                   symbol: "questionmark.circle", tint: .mint, type: .diophantine)
    ]

    var body: some View {
        NavigationStack(path: $navigator.path) {
            ScrollView {
                VStack(spacing: DSSpacing.m) {
                    // Hero header with app name and tagline
                    VStack(spacing: 2) {
                        Text("GetAns")
                            .font(.system(.title2, design: .rounded).weight(.bold))
                            .foregroundStyle(.primary)
                        Text("掌上数学助手")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, DSSpacing.s)
                    .padding(.bottom, DSSpacing.s)

                    DSSectionHeader(title: "工具", symbol: "square.grid.2x2")
                        .padding(.top, DSSpacing.xs)
                    VStack(spacing: DSSpacing.s) {
                        // 公式速查表 / 历史记录 — 横向并列,各自占一半宽度
                        HStack(spacing: DSSpacing.s) {
                            NavCard(
                                title: "公式速查",
                                subtitle: "\(FormulaCatalog.all.count) 条",
                                symbol: "book",
                                tint: .indigo,
                                page: .formulas
                            )
                            NavCard(
                                title: "历史记录",
                                subtitle: history.entries.isEmpty ? "空" : "\(history.entries.count) 条",
                                symbol: "clock.arrow.circlepath",
                                tint: .green,
                                page: .history
                            )
                        }
                    }

                    DSSectionHeader(title: "求解模式", symbol: "list.bullet")
                    VStack(spacing: DSSpacing.s) {
                        ForEach(modes) { mode in
                            Button {
                                Haptic.tap()
                                navigator.open(.from(mode.type))
                            } label: {
                                SolverModeRow(mode: mode)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, DSSpacing.s)
                .padding(.bottom, DSSpacing.m)
            }
            .navigationTitle("GetAns")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Navigator.Page.self) { page in
                pageDestination(page)
            }
        }
        // Watch-face widget taps open URLs like `getans://quadratic`. Route
        // them through the same Navigator the App Intents use so there's a
        // single place to handle deep links into the app.
        .onOpenURL { url in
            handleDeepLink(url)
        }
    }

    // MARK: - Deep link routing
    // URL scheme: `getans://<modeRaw>` (e.g. `getans://quadratic`).
    // Any path is accepted; we treat the host as the mode key so a single
    // host covers `getans://quadratic`, `getans://statistics`, etc.
    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "getans" else { return }
        let host = url.host?.lowercased() ?? ""
        guard let mode = SolverModeType(rawValue: host) else { return }
        Haptic.tap()
        navigator.popToRoot()
        navigator.open(.from(mode))
    }

    // MARK: - Page routing
    @ViewBuilder
    private func pageDestination(_ page: Navigator.Page) -> some View {
        switch page {
        case .quadratic:     QuadraticEquationView()
        case .linearSystem:  LinearSystemView()
        case .fractional:    FractionalEquationView()
        case .free:          FreeEquationView()
        case .factorization: FactorizationView()
        case .statistics:    StatisticsView()
        case .diophantine:   DiophantineView()
        case .history:       HistoryView()
        case .formulas:      FormulaView()
        case .formulaDetail(let f): FormulaDetailView(formula: f)
        case .formulaCalculator(let f): FormulaCalculatorView(formula: f)
        }
    }
}

// MARK: - Solver mode model

struct SolverMode: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color
    let type: SolverModeType
}

// MARK: - Solver mode row
struct SolverModeRow: View {
    let mode: SolverMode

    var body: some View {
        HStack(spacing: DSSpacing.m) {
            ZStack {
                Circle()
                    .fill(mode.tint.opacity(0.18))
                Image(systemName: mode.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(mode.tint)
            }
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(mode.title)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(mode.subtitle)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, DSSpacing.m)
        .padding(.vertical, DSSpacing.s + 2)
        .background(
            RoundedRectangle(cornerRadius: DSCorner.card, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DSCorner.card, style: .continuous)
                .stroke(Color.white.opacity(0.05), lineWidth: 0.5)
        )
    }
}

// MARK: - Nav card
// A small square card used for cross-mode tools (formulas, history).
private struct NavCard: View {
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color
    let page: Navigator.Page

    @ObservedObject private var navigator = Navigator.shared

    var body: some View {
        Button {
            Haptic.tap()
            navigator.open(page)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                ZStack {
                    Circle().fill(tint.opacity(0.18))
                    Image(systemName: symbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(tint)
                }
                .frame(width: 26, height: 26)
                Text(title)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DSSpacing.s)
            .padding(.vertical, DSSpacing.s + 2)
            .background(
                RoundedRectangle(cornerRadius: DSCorner.card, style: .continuous)
                    .fill(Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DSCorner.card, style: .continuous)
                    .stroke(Color.white.opacity(0.05), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ContentView()
}
