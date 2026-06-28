import SwiftUI

// MARK: - Formula detail
// Shows the formula prominently and its description / example below. When the
// formula has a `calculator`, an additional "代入计算" button lets the user
// jump into FormulaCalculatorView with the right inputs pre-declared.
struct FormulaDetailView: View {
    let formula: Formula
    @ObservedObject private var navigator = Navigator.shared

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.m) {
                DSSectionHeader(
                    title: formula.category.rawValue,
                    symbol: formula.category.symbol
                )

                DSCard {
                    VStack(alignment: .leading, spacing: DSSpacing.s) {
                        Text(formula.name)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(formula.expression)
                            .font(.system(.title3, design: .rounded).weight(.semibold))
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(3)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if formula.calculator != nil {
                    Button {
                        Haptic.tap()
                        navigator.open(.formulaCalculator(formula))
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                                .font(.caption.weight(.bold))
                            Text("代入数据计算")
                                .font(.body.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                                .fill(Color.accentColor)
                        )
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }

                DSCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("说明")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)
                        Text(formula.description)
                            .font(.callout)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if let example = formula.example {
                    DSCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("示例")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .tracking(0.6)
                            Text(example)
                                .font(.system(.callout, design: .monospaced))
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(.horizontal, DSSpacing.s)
            .padding(.bottom, DSSpacing.m)
        }
        .navigationTitle(formula.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        FormulaDetailView(formula: FormulaCatalog.all[0])
    }
}
