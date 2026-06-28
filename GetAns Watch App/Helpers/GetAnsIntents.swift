import AppIntents
import Foundation

// MARK: - App Intents for Siri / Shortcuts
// All intents are simple "open a screen" actions. App Intents can also accept
// parameters from Siri (e.g., "用 GetAns 解 x²-5x+6=0"), but watchOS has tight
// limits on background execution, so the heavy solve is left to the user
// tapping 求解 once the screen is open with inputs pre-filled.
//
// Each intent just appends a `Navigator.Page` to the shared navigation path.
// The ContentView is observing `Navigator.shared`, so when an intent runs the
// user sees the destination screen appear.

struct OpenQuadraticIntent: AppIntent {
    static var title: LocalizedStringResource = "解一元二次方程"
    static var description = IntentDescription("打开 GetAns 的一元二次方程求解器。")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "a", default: 1.0)
    var a: Double

    @Parameter(title: "b", default: 0.0)
    var b: Double

    @Parameter(title: "c", default: 0.0)
    var c: Double

    static var parameterSummary: some ParameterSummary {
        Summary("解 \(\.$a)x² + \(\.$b)x + \(\.$c) = 0")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        IntentBridge.shared.openQuadratic(a: a, b: b, c: c)
        return .result()
    }
}

struct OpenLinearSystemIntent: AppIntent {
    static var title: LocalizedStringResource = "解二元一次方程"
    static var description = IntentDescription("打开 GetAns 的二元一次方程组求解器。")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigator.shared.open(.linearSystem)
        return .result()
    }
}

struct OpenFractionalIntent: AppIntent {
    static var title: LocalizedStringResource = "解分式方程"
    static var description = IntentDescription("打开 GetAns 的分式方程求解器。")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigator.shared.open(.fractional)
        return .result()
    }
}

struct OpenFreeModeIntent: AppIntent {
    static var title: LocalizedStringResource = "打开自由模式"
    static var description = IntentDescription("打开 GetAns 的自由表达式求解器。")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigator.shared.open(.free)
        return .result()
    }
}

struct OpenFactorizationIntent: AppIntent {
    static var title: LocalizedStringResource = "因式分解"
    static var description = IntentDescription("打开 GetAns 的因式分解器。")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigator.shared.open(.factorization)
        return .result()
    }
}

struct OpenStatisticsIntent: AppIntent {
    static var title: LocalizedStringResource = "统计工具"
    static var description = IntentDescription("打开 GetAns 的统计工具,计算均值、方差、中位数等。")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigator.shared.open(.statistics)
        return .result()
    }
}

struct OpenHistoryIntent: AppIntent {
    static var title: LocalizedStringResource = "查看历史记录"
    static var description = IntentDescription("打开 GetAns 的历史记录列表。")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigator.shared.open(.history)
        return .result()
    }
}

struct OpenFormulasIntent: AppIntent {
    static var title: LocalizedStringResource = "查看公式速查表"
    static var description = IntentDescription("打开 GetAns 的数学公式速查表。")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigator.shared.open(.formulas)
        return .result()
    }
}

struct ShowLastResultIntent: AppIntent {
    static var title: LocalizedStringResource = "查看最近一次求解"
    static var description = IntentDescription("朗读最近一次求解的结果摘要。")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        if let entry = HistoryStore.shared.mostRecent {
            let dialog = IntentDialog(stringLiteral: entry.summary)
            Navigator.shared.open(.history)
            return .result(dialog: dialog)
        } else {
            return .result(dialog: "还没有求解记录。")
        }
    }
}

// MARK: - Shortcuts provider
// Registers every intent as a Siri / Shortcuts action. Each `AppShortcut`
// becomes available the first time the app launches (or after a system index
// rebuild) without any extra setup.
struct GetAnsShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenQuadraticIntent(),
            phrases: [
                "用\(.applicationName)解一元二次方程",
                "在\(.applicationName)里解\(.applicationName)的一元二次方程"
            ],
            shortTitle: "解一元二次方程",
            systemImageName: "x.squareroot"
        )
        AppShortcut(
            intent: OpenLinearSystemIntent(),
            phrases: [
                "用\(.applicationName)解二元一次方程",
                "打开\(.applicationName)的方程组"
            ],
            shortTitle: "解方程组",
            systemImageName: "number.square"
        )
        AppShortcut(
            intent: OpenFractionalIntent(),
            phrases: [
                "用\(.applicationName)解分式方程",
                "打开\(.applicationName)的分式"
            ],
            shortTitle: "解分式方程",
            systemImageName: "divide.circle"
        )
        AppShortcut(
            intent: OpenFreeModeIntent(),
            phrases: [
                "打开\(.applicationName)的自由模式",
                "用\(.applicationName)解自定义方程"
            ],
            shortTitle: "自由模式",
            systemImageName: "keyboard"
        )
        AppShortcut(
            intent: OpenFactorizationIntent(),
            phrases: [
                "用\(.applicationName)做因式分解",
                "打开\(.applicationName)的因式分解"
            ],
            shortTitle: "因式分解",
            systemImageName: "function"
        )
        AppShortcut(
            intent: OpenStatisticsIntent(),
            phrases: [
                "打开\(.applicationName)的统计工具",
                "用\(.applicationName)算均值和方差"
            ],
            shortTitle: "统计工具",
            systemImageName: "chart.bar"
        )
        AppShortcut(
            intent: OpenHistoryIntent(),
            phrases: [
                "查看\(.applicationName)的历史",
                "打开\(.applicationName)的求解记录"
            ],
            shortTitle: "历史记录",
            systemImageName: "clock.arrow.circlepath"
        )
        AppShortcut(
            intent: OpenFormulasIntent(),
            phrases: [
                "打开\(.applicationName)的公式表",
                "在\(.applicationName)里看公式"
            ],
            shortTitle: "公式速查",
            systemImageName: "book"
        )
        AppShortcut(
            intent: ShowLastResultIntent(),
            phrases: [
                "\(.applicationName)最近算的什么",
                "用\(.applicationName)念出最近一次结果"
            ],
            shortTitle: "最近结果",
            systemImageName: "waveform"
        )
    }
}
