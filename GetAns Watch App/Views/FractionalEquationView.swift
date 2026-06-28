import SwiftUI

// MVVM View for (ax + b)/(x + d) = c. Shows the rational curve plus a horizontal
// line y = c and the asymptote marker.
struct FractionalEquationView: View {
    @StateObject private var vm = FractionalViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.m) {
                DSFormula(text: "(ax + b) / (x + d) = c")

                DSSectionHeader(title: "参数", symbol: "slider.horizontal.3")
                DSCard {
                    VStack(spacing: DSSpacing.s) {
                        DSLabeledField(label: "a", placeholder: "分子 x 系数", text: $vm.aText)
                        DSLabeledField(label: "b", placeholder: "分子常数", text: $vm.bText)
                        DSLabeledField(label: "d", placeholder: "分母常数", text: $vm.dText)
                        DSLabeledField(label: "c", placeholder: "等式右侧常数", text: $vm.cText)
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
        .navigationTitle("分式方程")
    }

    @ViewBuilder
    private func resultSection(_ sol: FractionalSolution) -> some View {
        DSSectionHeader(title: "结果", symbol: "checkmark.seal")
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.s) {
                DSStatusBanner(
                    text: sol.description,
                    style: sol.isValid ? .success : (sol.description.contains("无") ? .error : .warning)
                )
                if let x = sol.x, sol.isValid {
                    Divider().background(Color.white.opacity(0.08))
                    DSResultRow(label: "x", value: String(format: "%.4f", x))
                }
            }
        }

        if !vm.curvePoints.isEmpty {
            DSSectionHeader(title: "函数图像", symbol: "chart.xyaxis.line")
            DSCard(padding: DSSpacing.s) {
                PolylineChartView(
                    dataSets: [
                        ChartDataSet(points: vm.curvePoints, color: .accentColor, lineWidth: 1.2),
                        ChartDataSet(points: vm.constantLine, color: .orange, lineWidth: 1.0)
                    ],
                    markers: (vm.rootMarker.map { [$0] } ?? []) + (vm.asymptoteMarker.map { [$0] } ?? [])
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
}

#Preview {
    NavigationStack { FractionalEquationView() }
}
