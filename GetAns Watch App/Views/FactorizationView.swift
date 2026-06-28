import SwiftUI

// MVVM View for polynomial factorization. Shows factor list, step-by-step text,
// and a flowchart showing which strategies fired.
struct FactorizationView: View {
    @StateObject private var vm = FactorizationViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.m) {
                DSFormula(text: "P(x) = ?")

                DSSectionHeader(title: "多项式", symbol: "function")
                DSCard {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("输入 (例: x^2-4)")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                        TextField("点此输入或用下方键盘", text: $vm.input, axis: .vertical)
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.primary)
                            .textFieldStyle(.plain)
                            .lineLimit(1...2)
                            .padding(.horizontal, DSSpacing.s)
                            .padding(.vertical, DSSpacing.s)
                            .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                                    .fill(Color.white.opacity(0.05))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                                    .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                            )
                    }
                }

                DSSolveButton(title: "因式分解", action: { Haptic.success(); vm.factorize() })
                    .padding(.top, DSSpacing.xs)

                if !vm.factors.isEmpty {
                    DSSectionHeader(title: "分解结果", symbol: "list.bullet.rectangle")
                    DSCard {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(0..<vm.factors.count, id: \.self) { i in
                                HStack(alignment: .firstTextBaseline, spacing: 6) {
                                    Image(systemName: "circle.fill")
                                        .font(.system(size: 5))
                                        .foregroundStyle(.green)
                                    Text(vm.factors[i])
                                        .font(.system(.body, design: .monospaced).weight(.medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                }
                            }
                        }
                    }
                }

                if !vm.errorMessage.isEmpty {
                    DSStatusBanner(text: vm.errorMessage, style: .error)
                }

                if !vm.flowNodes.isEmpty {
                    DSSectionHeader(title: "分解流程", symbol: "arrow.triangle.branch")
                    DSCard(padding: DSSpacing.s) {
                        FlowChartView(nodes: vm.flowNodes, title: "")
                            .frame(minHeight: 80)
                    }
                }

                if !vm.steps.isEmpty {
                    DSSectionHeader(title: "分解过程", symbol: "list.number")
                    DSStepList(steps: vm.steps)
                }

                DSSectionHeader(title: "键盘", symbol: "keyboard")
                PolyKeyboard(
                    onTap: { vm.input += $0 },
                    onDelete: { if !vm.input.isEmpty { vm.input.removeLast() } },
                    onClear: { vm.input = "" }
                )
            }
            .padding(.horizontal, DSSpacing.s)
            .padding(.bottom, DSSpacing.m)
        }
        .navigationTitle("因式分解")
    }
}

// MARK: - Polynomial keyboard
struct PolyKeyboard: View {
    let onTap: (String) -> Void
    let onDelete: () -> Void
    let onClear: () -> Void

    enum Layout: String, CaseIterable {
        case digits = "数字"
        case letters = "字母"
    }
    @State private var layout: Layout = .digits

    private let digitRow1: [(String, KeyRole)] = [("7", .number), ("8", .number), ("9", .number), ("+", .operator), ("(", .bracket)]
    private let digitRow2: [(String, KeyRole)] = [("4", .number), ("5", .number), ("6", .number), ("-", .operator), (")", .bracket)]
    private let digitRow3: [(String, KeyRole)] = [("1", .number), ("2", .number), ("3", .number), ("*", .operator), ("^", .operator)]
    private let digitRow4: [(String, KeyRole)] = [(".", .number), ("0", .number), ("/", .operator), ("=", .operator), (",", .operator)]

    private let letterRow1: [(String, KeyRole)] = [("a", .letter), ("b", .letter), ("c", .letter), ("d", .letter), ("e", .letter)]
    private let letterRow2: [(String, KeyRole)] = [("f", .letter), ("g", .letter), ("h", .letter), ("i", .letter), ("j", .letter)]
    private let letterRow3: [(String, KeyRole)] = [("k", .letter), ("l", .letter), ("m", .letter), ("n", .letter), ("o", .letter)]
    private let letterRow4: [(String, KeyRole)] = [("p", .letter), ("q", .letter), ("r", .letter), ("s", .letter), ("t", .letter)]
    private let letterRow5: [(String, KeyRole)] = [("u", .letter), ("v", .letter), ("w", .letter), ("x", .letter), ("y", .letter)]
    private let letterRow6: [(String, KeyRole)] = [("z", .letter), ("+", .operator), ("-", .operator), ("*", .operator), ("^", .operator)]

    var body: some View {
        DSCard(padding: DSSpacing.s) {
            VStack(spacing: 5) {
                HStack(spacing: 5) {
                    ModeToggle(title: "123", icon: "number", isActive: layout == .digits) {
                        Haptic.tap(); layout = .digits
                    }
                    ModeToggle(title: "ABC", icon: "character", isActive: layout == .letters) {
                        Haptic.tap(); layout = .letters
                    }
                }

                switch layout {
                case .digits:
                    VStack(spacing: 5) {
                        rowView(digitRow1)
                        rowView(digitRow2)
                        rowView(digitRow3)
                        rowView(digitRow4)
                        HStack(spacing: 5) {
                            KeyButton(label: "x", role: .variable, action: { onTap("x") })
                            KeyButton(label: "y", role: .variable, action: { onTap("y") })
                            KeyButton(label: "z", role: .variable, action: { onTap("z") })
                            Button(action: { Haptic.warning(); onDelete() }) {
                                Image(systemName: "delete.left")
                                    .font(.system(size: 17, weight: .semibold))
                                    .frame(maxWidth: .infinity).frame(height: 40)
                                    .background(
                                        RoundedRectangle(cornerRadius: DSCorner.key, style: .continuous)
                                            .fill(LinearGradient(colors: [Color.orange.opacity(0.5), Color.orange.opacity(0.28)],
                                                                 startPoint: .top, endPoint: .bottom))
                                    )
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                            Button(action: { Haptic.error(); onClear() }) {
                                Image(systemName: "trash")
                                    .font(.system(size: 17, weight: .semibold))
                                    .frame(maxWidth: .infinity).frame(height: 40)
                                    .background(
                                        RoundedRectangle(cornerRadius: DSCorner.key, style: .continuous)
                                            .fill(LinearGradient(colors: [Color.red.opacity(0.55), Color.red.opacity(0.3)],
                                                                 startPoint: .top, endPoint: .bottom))
                                    )
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                case .letters:
                    VStack(spacing: 5) {
                        rowView(letterRow1)
                        rowView(letterRow2)
                        rowView(letterRow3)
                        rowView(letterRow4)
                        rowView(letterRow5)
                        rowView(letterRow6)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func rowView(_ items: [(String, KeyRole)]) -> some View {
        HStack(spacing: 5) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                KeyButton(label: item.0, role: item.1, action: { onTap(item.0) })
            }
            if items.count < 5 {
                ForEach(0..<(5 - items.count), id: \.self) { _ in
                    Color.clear.frame(maxWidth: .infinity).frame(height: 40)
                }
            }
        }
    }
}

#Preview {
    NavigationStack { FactorizationView() }
}
