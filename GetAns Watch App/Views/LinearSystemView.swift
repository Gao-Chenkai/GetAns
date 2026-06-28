import SwiftUI

// MVVM View for a 2×2 linear system. Displays two lines on a chart plus their
// intersection point.
struct LinearSystemView: View {
    @StateObject private var vm = LinearSystemViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.m) {
                DSFormula(text: "a₁x + b₁y = c₁\na₂x + b₂y = c₂")

                DSSectionHeader(title: "第一个方程", symbol: "1.circle")
                DSCard {
                    VStack(spacing: DSSpacing.s) {
                        DSLabeledField(label: "a₁", placeholder: "x 系数", text: $vm.a1Text)
                        DSLabeledField(label: "b₁", placeholder: "y 系数", text: $vm.b1Text)
                        DSLabeledField(label: "c₁", placeholder: "常数项", text: $vm.c1Text)
                    }
                }

                DSSectionHeader(title: "第二个方程", symbol: "2.circle")
                DSCard {
                    VStack(spacing: DSSpacing.s) {
                        DSLabeledField(label: "a₂", placeholder: "x 系数", text: $vm.a2Text)
                        DSLabeledField(label: "b₂", placeholder: "y 系数", text: $vm.b2Text)
                        DSLabeledField(label: "c₂", placeholder: "常数项", text: $vm.c2Text)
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
        .navigationTitle("二元一次方程")
    }

    @ViewBuilder
    private func resultSection(_ sol: LinearSystemSolution) -> some View {
        DSSectionHeader(title: "结果", symbol: "checkmark.seal")
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.s) {
                DSStatusBanner(text: sol.description, style: statusStyle(for: sol))
                if let x = sol.x, let y = sol.y {
                    Divider().background(Color.white.opacity(0.08))
                    DSResultRow(label: "x", value: String(format: "%.4f", x))
                    DSResultRow(label: "y", value: String(format: "%.4f", y))
                }
            }
        }

        if !vm.line1Points.isEmpty && !vm.line2Points.isEmpty {
            DSSectionHeader(title: "函数图像", symbol: "chart.xyaxis.line")
            DSCard(padding: DSSpacing.s) {
                PolylineChartView(
                    dataSets: [
                        ChartDataSet(points: vm.line1Points, color: .accentColor, lineWidth: 1.2),
                        ChartDataSet(points: vm.line2Points, color: .purple, lineWidth: 1.2)
                    ],
                    markers: vm.intersection.map { [$0] } ?? []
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

    private func statusStyle(for sol: LinearSystemSolution) -> DSStatusBanner.Style {
        guard sol.x != nil else { return .warning }
        return .success
    }
}

#Preview {
    NavigationStack { LinearSystemView() }
}
