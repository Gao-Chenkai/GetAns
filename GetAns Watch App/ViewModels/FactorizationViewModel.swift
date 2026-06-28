import Foundation
import SwiftUI
import Combine

// ViewModel for factorization. Parses input string → MultiVarPolynomial, calls
// factorizeWithSteps(), and builds a flowchart describing which strategies fired.
@MainActor
final class FactorizationViewModel: ObservableObject {

    @Published var input: String = ""
    @Published var factors: [String] = []
    @Published var steps: [String] = []
    @Published var errorMessage: String = ""
    @Published var flowNodes: [FlowNode] = []

    // Strategy labels used to build the flowchart (in priority order). They match
    // the order in Polynomial.factorizeWithSteps().
    private let strategyLabels = [
        "提公因式 (GCF)",
        "完全平方 / 平方差公式",
        "十字相乘 (二次三项式)",
        "主元法",
        "分组分解",
        "换元法",
        "添项法 (后备)"
    ]

    func factorize() {
        factors = []; steps = []; errorMessage = ""; flowNodes = []

        guard !input.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "请输入多项式"
            HistoryStore.shared.add(
                HistorySnapshot.factorization(input: input, factors: [])
            )
            return
        }
        guard let poly = PolynomialParser.parse(input) else {
            errorMessage = "解析失败，请检查输入格式"
            HistoryStore.shared.add(
                HistorySnapshot.factorization(input: input, factors: [])
            )
            return
        }
        if poly.isZero {
            errorMessage = "多项式为 0"
            HistoryStore.shared.add(
                HistorySnapshot.factorization(input: input, factors: [])
            )
            return
        }
        let degree = (poly.items.map { $0.totalDegree() }.max() ?? 0)
        if degree <= 1 {
            errorMessage = "次数太低，无需因式分解"
            HistoryStore.shared.add(
                HistorySnapshot.factorization(input: input, factors: [])
            )
            return
        }

        let (f, s) = poly.factorizeWithSteps()
        factors = f
        steps = s
        buildFlowChart()
        HistoryStore.shared.add(
            HistorySnapshot.factorization(input: input, factors: f)
        )
    }

    // Map each strategy label to the exact keyword(s) that would appear in steps
    // when that specific strategy actually fires.
    private let keywordMap: [String: [String]] = [
        "提公因式 (GCF)":              ["【提取公因数】", "【提取公因式】"],
        "完全平方 / 平方差公式":       ["公式法：完全平方", "公式法：平方差", "公式法：立方和/差"],
        "十字相乘 (二次三项式)":       ["十字相乘法", "【十字相乘】"],
        "主元法":                       ["【主元法】"],
        "分组分解":                     ["【分组分解法】"],
        "换元法":                       ["【换元法】"],
        "添项法 (后备)":                ["【添项法】", "【枚举法】"]
    ]

    private func buildFlowChart() {
        let joined = steps.joined()
        var nodes: [FlowNode] = []
        for label in strategyLabels {
            let keywords = keywordMap[label] ?? []
            // A node is active only if its specific keyword(s) appear in the steps text.
            // As a fallback, also light up if the steps explicitly contain the label itself.
            let active = keywords.contains { joined.contains($0) } || joined.contains(label)
            nodes.append(FlowNode(title: label, isActive: active))
        }
        nodes.append(FlowNode(title: "输出结果", isActive: true))
        flowNodes = nodes
    }
}
