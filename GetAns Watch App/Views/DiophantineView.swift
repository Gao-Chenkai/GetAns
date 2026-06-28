import SwiftUI

// MARK: - Diophantine equation solver view
// Solves ax + by = c for integer solutions. Supports four constraint modes:
// all integers, positive integers, natural numbers, and a custom range.
struct DiophantineView: View {
    @StateObject private var vm = DiophantineViewModel()

    private let solTypeOptions = ["整数", "正整数", "自然数", "取值范围"]

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.m) {
                DSFormula(text: "ax + by = c")

                DSSectionHeader(title: "系数", symbol: "pencil.and.list.clipboard")
                DSCard {
                    VStack(spacing: DSSpacing.s) {
                        DSLabeledField(label: "a", placeholder: "x 系数", text: $vm.aText)
                        DSLabeledField(label: "b", placeholder: "y 系数", text: $vm.bText)
                        DSLabeledField(label: "c", placeholder: "常数项", text: $vm.cText)
                    }
                }

                DSSectionHeader(title: "解的类型", symbol: "scope")
                DSCard {
                    VStack(spacing: DSSpacing.s) {
                        Picker("解的类型", selection: $vm.solTypeIndex) {
                            ForEach(0..<solTypeOptions.count, id: \.self) { i in
                                Text(solTypeOptions[i]).tag(i)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(height: 80)
                    }
                }

                if vm.showRangeFields {
                    DSSectionHeader(title: "取值范围", symbol: "arrow.left.and.right")
                    DSCard {
                        VStack(spacing: DSSpacing.s) {
                            HStack(spacing: DSSpacing.s) {
                                DSLabeledField(label: "xMin", placeholder: "最小值", text: $vm.xMinText, monospaced: true)
                                DSLabeledField(label: "xMax", placeholder: "最大值", text: $vm.xMaxText, monospaced: true)
                            }
                            HStack(spacing: DSSpacing.s) {
                                DSLabeledField(label: "yMin", placeholder: "最小值", text: $vm.yMinText, monospaced: true)
                                DSLabeledField(label: "yMax", placeholder: "最大值", text: $vm.yMaxText, monospaced: true)
                            }
                        }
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
        .navigationTitle("不定方程")
    }

    @ViewBuilder
    private func resultSection(_ sol: DiophantineSolution) -> some View {
        DSSectionHeader(title: "结果", symbol: "checkmark.seal")
        DSCard {
            VStack(alignment: .leading, spacing: DSSpacing.s) {
                DSStatusBanner(text: sol.description, style: sol.hasSolution ? .success : .warning)

                if sol.hasSolution, let gx = sol.generalX, let gy = sol.generalY {
                    Divider().background(Color.white.opacity(0.08))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("通解")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(gx)
                            .font(.system(.caption, design: .monospaced))
                        Text(gy)
                            .font(.system(.caption, design: .monospaced))
                    }
                    .foregroundStyle(.primary)
                }

                if !sol.sampleSolutions.isEmpty {
                    Divider().background(Color.white.opacity(0.08))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("解列表")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        ForEach(sol.sampleSolutions.indices, id: \.self) { i in
                            let s = sol.sampleSolutions[i]
                            HStack(spacing: 4) {
                                Text("x = \(s.x), y = \(s.y)")
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(.primary.opacity(0.85))
                                if i < 5 {
                                    Text("✓")
                                        .font(.system(size: 8, design: .monospaced))
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                    }
                }
            }
        }

        if !sol.steps.isEmpty {
            DSSectionHeader(title: "解题过程", symbol: "list.number")
            DSStepList(steps: sol.steps)
        }
    }
}

#Preview {
    NavigationStack { DiophantineView() }
}
