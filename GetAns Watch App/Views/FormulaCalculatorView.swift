import SwiftUI

// MARK: - Formula calculator
// Generic plug-in calculator. Given a Formula + its FormulaCalculator, renders
// one input row per Field, a Calculate button, and a result panel that fills in
// as the user types. Validates inputs lazily — invalid / out-of-range values
// show a banner rather than crashing.
struct FormulaCalculatorView: View {
    let formula: Formula
    @State private var inputStrings: [String: String] = [:]
    @State private var result: [String: Double]? = nil
    @State private var errorText: String? = nil

    private var calculator: FormulaCalculator {
        // We only ever construct this view with a formula that has a calculator.
        formula.calculator!
    }

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.m) {
                DSSectionHeader(title: "公式", symbol: "function")
                DSCard {
                    Text(formula.expression)
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                DSSectionHeader(title: "输入", symbol: "arrow.down.right.circle")
                DSCard {
                    VStack(spacing: DSSpacing.s) {
                        ForEach(calculator.inputs) { field in
                            DSLabeledField(
                                label: field.label,
                                placeholder: field.placeholder,
                                text: bindingForInput(field.id),
                                monospaced: true
                            )
                        }
                    }
                }

                DSSolveButton(title: "计算", action: compute)
                    .padding(.top, DSSpacing.xs)

                if let err = errorText {
                    DSStatusBanner(text: err, style: .error)
                } else if let res = result {
                    DSSectionHeader(title: "结果", symbol: "checkmark.seal")
                    DSCard {
                        VStack(alignment: .leading, spacing: DSSpacing.s) {
                            ForEach(calculator.outputs) { field in
                                if let v = res[field.id] {
                                    DSResultRow(label: field.label, value: format(v))
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, DSSpacing.s)
            .padding(.bottom, DSSpacing.m)
        }
        .navigationTitle(formula.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { clearResults() }
    }

    // MARK: - Helpers
    private func bindingForInput(_ id: String) -> Binding<String> {
        Binding(
            get: { inputStrings[id, default: ""] },
            set: { newValue in
                inputStrings[id] = newValue
                // Recompute live for a snappier feel, but only on valid input.
                if calculator.inputs.allSatisfy({ Double(inputStrings[$0.id] ?? "") != nil }) {
                    compute()
                } else {
                    result = nil
                    errorText = nil
                }
            }
        )
    }

    private func clearResults() {
        result = nil
        errorText = nil
    }

    private func compute() {
        var parsed: [String: Double] = [:]
        for field in calculator.inputs {
            let raw = (inputStrings[field.id] ?? "").trimmingCharacters(in: .whitespaces)
            guard !raw.isEmpty, let v = Double(raw) else {
                errorText = "请检查输入 (\(field.label) 无效)"
                result = nil
                return
            }
            parsed[field.id] = v
        }
        guard let output = calculator.compute(parsed) else {
            errorText = "输入值不合法或公式无解"
            result = nil
            return
        }
        errorText = nil
        result = output
    }

    private func format(_ v: Double) -> String {
        if v.rounded() == v && abs(v) < 1e9 {
            return String(format: "%.4f", v)
        }
        return String(format: "%.6g", v)
    }
}

#Preview {
    NavigationStack {
        FormulaCalculatorView(formula: FormulaCatalog.all[0])
    }
}
