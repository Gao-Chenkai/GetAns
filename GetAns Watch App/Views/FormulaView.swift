import SwiftUI

// MARK: - Formula browser
// A category-by-category list of math formulas. Tapping a row opens
// FormulaDetailView. Designed to be readable on a small watch face — each
// formula is one centered monospaced line, with the description below.
struct FormulaView: View {
    @ObservedObject private var navigator = Navigator.shared
    private let grouped = FormulaCatalog.grouped()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DSSpacing.m) {
                ForEach(grouped, id: \.0) { category, formulas in
                    DSSectionHeader(title: category.rawValue, symbol: category.symbol)
                    VStack(spacing: DSSpacing.xs) {
                        ForEach(formulas) { formula in
                            Button {
                                Haptic.tap()
                                navigator.open(.formulaDetail(formula))
                            } label: {
                                FormulaRow(formula: formula)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, DSSpacing.s)
            .padding(.bottom, DSSpacing.m)
        }
        .navigationTitle("公式速查表")
    }
}

// MARK: - Formula row
private struct FormulaRow: View {
    let formula: Formula

    var body: some View {
        HStack(spacing: DSSpacing.s) {
            ZStack {
                Circle()
                    .fill(formula.category.tint.opacity(0.18))
                Image(systemName: formula.category.symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(formula.category.tint)
            }
            .frame(width: 26, height: 26)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(formula.name)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.primary)
                    if formula.calculator != nil {
                        Text("试算")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Color.accentColor)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(
                                Capsule().fill(Color.accentColor.opacity(0.18))
                            )
                    }
                }
                Text(formula.expression)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, DSSpacing.s)
        .padding(.vertical, DSSpacing.s)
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

#Preview {
    NavigationStack { FormulaView() }
}
