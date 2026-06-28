import SwiftUI

// Free-form expression solver. The View owns UI state (which field is "active"
// for the on-screen keyboard). All math state lives in FreeModeViewModel.
struct FreeEquationView: View {
    @StateObject private var vm = FreeModeViewModel()
    @State private var activeField: ActiveField = .left

    enum ActiveField {
        case left, right, variables
    }

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.m) {
                DSFormula(text: "左式 = 右式")

                DSSectionHeader(title: "表达式", symbol: "doc.text")
                DSCard {
                    VStack(alignment: .leading, spacing: DSSpacing.s) {
                        fieldView(title: "左表达式", text: $vm.leftExpression, isActive: activeField == .left) {
                            activeField = .left
                        }
                        HStack {
                            Spacer()
                            Image(systemName: "equal")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.vertical, -2)
                        fieldView(title: "右表达式", text: $vm.rightExpression, isActive: activeField == .right) {
                            activeField = .right
                        }
                        fieldView(title: "未知数(逗号分隔)", text: $vm.variablesText, isActive: activeField == .variables) {
                            activeField = .variables
                        }
                    }
                }

                DSSolveButton(title: "求解", action: { Haptic.success(); vm.solve() })
                    .padding(.top, DSSpacing.xs)

                if let r = vm.result {
                    DSSectionHeader(title: "结果", symbol: "checkmark.seal")
                    DSCard {
                        VStack(alignment: .leading, spacing: DSSpacing.s) {
                            DSStatusBanner(text: r.description, style: r.success ? .success : .error)
                            if r.success {
                                Divider().background(Color.white.opacity(0.08))
                                let vars = vm.variablesText
                                    .split(separator: ",")
                                    .map { String($0).trimmingCharacters(in: .whitespaces) }
                                ForEach(0..<r.values.count, id: \.self) { i in
                                    if i < vars.count {
                                        DSResultRow(label: vars[i], value: r.values[i].display, accent: true)
                                    }
                                }
                            }
                        }
                    }
                }

                DSSectionHeader(title: "键盘", symbol: "keyboard")
                SymbolKeyboard(
                    onTap: { symbol in insertSymbol(symbol) },
                    onDelete: { deleteSymbol() },
                    onClear: { clearField() }
                )
            }
            .padding(.horizontal, DSSpacing.s)
            .padding(.bottom, DSSpacing.m)
        }
        .navigationTitle("自由模式")
    }

    // MARK: - Field
    @ViewBuilder
    private func fieldView(title: String, text: Binding<String>, isActive: Bool, onTap: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            TextField("点此输入或用下方键盘", text: text, axis: .vertical)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(.primary)
                .textFieldStyle(.plain)
                .lineLimit(1...2)
                .padding(.horizontal, DSSpacing.s)
                .padding(.vertical, DSSpacing.s)
                .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                        .fill(isActive ? Color.accentColor.opacity(0.18) : Color.white.opacity(0.05))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                        .stroke(isActive ? Color.accentColor.opacity(0.6) : Color.white.opacity(0.08),
                                lineWidth: isActive ? 1 : 0.5)
                )
                .onTapGesture { onTap() }
        }
    }

    private func insertSymbol(_ symbol: String) {
        switch activeField {
        case .left: vm.leftExpression += symbol
        case .right: vm.rightExpression += symbol
        case .variables: vm.variablesText += symbol
        }
    }

    private func deleteSymbol() {
        switch activeField {
        case .left: if !vm.leftExpression.isEmpty { vm.leftExpression.removeLast() }
        case .right: if !vm.rightExpression.isEmpty { vm.rightExpression.removeLast() }
        case .variables: if !vm.variablesText.isEmpty { vm.variablesText.removeLast() }
        }
    }

    private func clearField() {
        switch activeField {
        case .left: vm.leftExpression = ""
        case .right: vm.rightExpression = ""
        case .variables: vm.variablesText = ""
        }
    }
}

// MARK: - Symbol keyboard
// Custom on-screen keyboard. Three layouts (digits, letters, functions) and a
// 5th row with x/y/z plus delete/clear.
struct SymbolKeyboard: View {
    let onTap: (String) -> Void
    let onDelete: () -> Void
    let onClear: () -> Void

    enum Layout: String, CaseIterable {
        case digits = "数字"
        case letters = "字母"
        case functions = "函数"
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

    private let funcRow1: [(String, KeyRole)] = [("sin", .function), ("cos", .function), ("tan", .function), ("√", .function), ("(", .bracket)]
    private let funcRow2: [(String, KeyRole)] = [("ln", .function), ("log", .function), ("exp", .function), ("abs", .function), (")", .bracket)]
    private let funcRow3: [(String, KeyRole)] = [("π", .function), ("e", .function), ("x", .variable), ("y", .variable), ("z", .variable)]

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
                    ModeToggle(title: "ƒ", icon: "function", isActive: layout == .functions) {
                        Haptic.tap(); layout = .functions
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
                case .functions:
                    VStack(spacing: 5) {
                        rowView(funcRow1)
                        rowView(funcRow2)
                        rowView(funcRow3)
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
    NavigationStack { FreeEquationView() }
}
