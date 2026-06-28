import SwiftUI

// MVVM View for ax² + bx + c = 0. All state (inputs, solution, chart points) lives in
// QuadraticViewModel — the View only binds to @Published properties.
//
// Layout: a single scroll view stacking section cards in a consistent hierarchy:
//   1. Formula header
//   2. Inputs card
//   3. Solve button
//   4. Result card (verdict + roots)
//   5. Chart card (when available)
//   6. Steps card
struct QuadraticEquationView: View {
    @StateObject private var vm = QuadraticViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.m) {
                DSFormula(text: "ax² + bx + c = 0")

                DSSectionHeader(title: "系数", symbol: "slider.horizontal.3")
                DSCard {
                    VStack(spacing: DSSpacing.s) {
                        DSLabeledField(label: "a", placeholder: "二次项系数", text: $vm.aText)
                        DSLabeledField(label: "b", placeholder: "一次项系数", text: $vm.bText)
                        DSLabeledField(label: "c", placeholder: "常数项", text: $vm.cText)
                    }
                }

                DSSolveButton(title: "求解", action: { vm.solve() })
                    .padding(.top, DSSpacing.xs)

                if let sol = vm.solution {
                    resultSection(sol)
                }
            }
            .padding(.horizontal, DSSpacing.s)
            .padding(.bottom, DSSpacing.m)
        }
        .navigationTitle("一元二次方程")
        .onAppear { consumePendingInputs() }
    }

    // If a Siri intent passed coefficients, apply them and auto-solve.
    private func consumePendingInputs() {
        guard let pending = IntentBridge.shared.consumeQuadratic() else { return }
        vm.aText = String(pending.a)
        vm.bText = String(pending.b)
        vm.cText = String(pending.c)
        vm.solve()
    }

    // MARK: - Result section
    @ViewBuilder
    private func resultSection(_ sol: QuadraticSolution) -> some View {
        DSSectionHeader(title: "结果", symbol: "checkmark.seal")
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.s) {
                DSStatusBanner(text: sol.description, style: statusStyle(for: sol))

                if let x1 = sol.x1, let x2 = sol.x2 {
                    Divider().background(Color.white.opacity(0.08))
                    if x1 == x2 {
                        DSResultRow(label: "x", value: String(format: "%.4f", x1))
                    } else {
                        DSResultRow(label: "x₁", value: String(format: "%.4f", x1))
                        DSResultRow(label: "x₂", value: String(format: "%.4f", x2))
                    }
                }
            }
        }

        if !vm.curvePoints.isEmpty {
            DSSectionHeader(title: "函数图像", symbol: "chart.xyaxis.line")
            DSCard(padding: DSSpacing.s) {
                PolylineChartView(
                    dataSets: [ChartDataSet(points: vm.curvePoints, color: .accentColor, lineWidth: 1.5)],
                    markers: vm.rootMarkers + (vm.vertexMarker.map { [$0] } ?? [])
                )
                .frame(height: 110)
                .padding(.top, 2)
            }
        }

        if !sol.steps.isEmpty {
            DSSectionHeader(title: "解题过程", symbol: "list.number")
            DSStepList(steps: sol.steps)
        }
    }

    private func statusStyle(for sol: QuadraticSolution) -> DSStatusBanner.Style {
        guard let _ = sol.x1 else { return .error }
        if sol.description.contains("无") || sol.description.contains("退化") { return .warning }
        return .success
    }
}

#Preview {
    NavigationStack { QuadraticEquationView() }
}
