import SwiftUI
#if canImport(WatchKit)
import WatchKit
#endif

// MARK: - Haptic feedback (safe for all platforms)
enum Haptic {
    static func tap() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.click)
        #endif
    }
    static func success() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.success)
        #endif
    }
    static func warning() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.directionUp)
        #endif
    }
    static func error() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.retry)
        #endif
    }
}

// MARK: - Design Tokens
// Centralized spacing and sizing for the app.
enum DSSpacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 6
    static let m: CGFloat = 10
    static let l: CGFloat = 14
    static let xl: CGFloat = 18
}

enum DSCorner {
    static let card: CGFloat = 12
    static let pill: CGFloat = 999
    static let input: CGFloat = 10
    static let key: CGFloat = 8
}

// MARK: - Card container
// A reusable rounded card that follows watchOS aesthetic: subtle material surface,
// inset padding, and proper corner radius. Use as the primary building block for
// grouped content (form, result, steps, etc.).
struct DSCard<Content: View>: View {
    let padding: CGFloat
    let content: () -> Content

    init(padding: CGFloat = DSSpacing.m, @ViewBuilder _ content: @escaping () -> Content) {
        self.padding = padding
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: DSCorner.card, style: .continuous)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DSCorner.card, style: .continuous)
                    .stroke(Color.white.opacity(0.05), lineWidth: 0.5)
            )
    }
}

// MARK: - Section header
// Lightweight label used above each card. Uses a small accent dot + caption text.
struct DSSectionHeader: View {
    let title: String
    var symbol: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let symbol = symbol {
                Image(systemName: symbol)
                    .font(.caption2)
                    .foregroundStyle(.tint)
            }
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .tracking(0.6)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 2)
    }
}

// MARK: - Formula display
// Centered, monospaced expression in a soft surface. Used for the equation header
// of each mode.
struct DSFormula: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(.title3, design: .rounded).weight(.semibold))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, DSSpacing.s)
            .padding(.horizontal, DSSpacing.m)
            .background(
                RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                    .fill(Color.accentColor.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                    .stroke(Color.accentColor.opacity(0.25), lineWidth: 0.5)
            )
    }
}

// MARK: - Labeled input field
// A field with an optional leading label and a soft inset background. Following
// Apple HIG: clear label, generous tap target, no border noise.
struct DSLabeledField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    var axis: Axis = .horizontal
    var monospaced: Bool = false

    var body: some View {
        HStack(spacing: DSSpacing.s) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .leading)
            TextField(placeholder, text: $text, axis: axis)
                .font(monospaced ? .system(.body, design: .monospaced) : .body)
                .foregroundStyle(.primary)
                .textFieldStyle(.plain)
                .multilineTextAlignment(.leading)
        }
        .padding(.horizontal, DSSpacing.m)
        .padding(.vertical, DSSpacing.s + 2)
        .background(
            RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
        )
    }
}

// MARK: - Primary solve button
// Prominent button styled to feel like the main action on a screen.
struct DSSolveButton: View {
    let title: String
    let action: () -> Void
    var symbol: String = "play.fill"

    var body: some View {
        Button {
            Haptic.tap()
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.caption.weight(.bold))
                Text(title)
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
}

// MARK: - Result row
// A row that displays a label on the left and a value on the right, with a soft
// divider above for grouping inside result cards.
struct DSResultRow: View {
    let label: String
    let value: String
    var accent: Bool = true

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)
            Spacer(minLength: 6)
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .foregroundStyle(accent ? .green : .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

// MARK: - Status banner
// Compact banner used to communicate the high-level verdict of a solve. Color is
// driven by the `style` semantic so the rest of the system stays neutral.
struct DSStatusBanner: View {
    enum Style { case success, warning, error, info }

    let text: String
    let style: Style

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.caption.weight(.semibold))
            Text(text)
                .font(.caption.weight(.medium))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, DSSpacing.m)
        .padding(.vertical, DSSpacing.s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DSCorner.input, style: .continuous)
                .fill(tint.opacity(0.15))
        )
    }

    private var symbol: String {
        switch style {
        case .success: return "checkmark.seal.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error:   return "xmark.octagon.fill"
        case .info:    return "info.circle.fill"
        }
    }

    private var tint: Color {
        switch style {
        case .success: return .green
        case .warning: return .orange
        case .error:   return .red
        case .info:    return .accentColor
        }
    }
}

// MARK: - Step list
// Renders an ordered, monospaced list of solution steps inside a card.
struct DSStepList: View {
    let steps: [String]

    var body: some View {
        DSCard(padding: DSSpacing.s) {
            VStack(alignment: .leading, spacing: 5) {
                ForEach(Array(steps.enumerated()), id: \.offset) { idx, line in
                    HStack(alignment: .top, spacing: 6) {
                        Text("\(idx + 1).")
                            .font(.system(.caption2, design: .monospaced).weight(.semibold))
                            .foregroundStyle(.tint)
                            .frame(width: 18, alignment: .trailing)
                        Text(line)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(.primary.opacity(0.85))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Key styles
enum KeyRole {
    case number       // 0-9, dot
    case letter       // a-z
    case `operator`   // + - * / ^ =
    case bracket      // ( )
    case function     // sin, cos, sqrt, log, …
    case action       // delete, clear, mode switch
    case variable     // x y z in polynomial mode
}

struct KeyButton: View {
    let label: String
    let role: KeyRole
    let action: () -> Void
    var height: CGFloat = 40

    var body: some View {
        Button(action: {
            Haptic.tap()
            action()
        }) {
            Text(label)
                .font(.system(size: label.count <= 2 ? 17 : 11,
                              weight: role == .action ? .semibold : .medium,
                              design: .monospaced))
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(
                    RoundedRectangle(cornerRadius: DSCorner.key, style: .continuous)
                        .fill(fillGradient)
                )
                .foregroundStyle(foregroundColor)
                .overlay(
                    RoundedRectangle(cornerRadius: DSCorner.key, style: .continuous)
                        .stroke(strokeColor, lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }

    private var fillGradient: LinearGradient {
        switch role {
        case .number:   return LinearGradient(colors: [Color.white.opacity(0.12), Color.white.opacity(0.04)],
                                              startPoint: .top, endPoint: .bottom)
        case .letter:   return LinearGradient(colors: [Color.teal.opacity(0.32), Color.teal.opacity(0.14)],
                                              startPoint: .top, endPoint: .bottom)
        case .operator: return LinearGradient(colors: [Color.accentColor.opacity(0.45), Color.accentColor.opacity(0.22)],
                                              startPoint: .top, endPoint: .bottom)
        case .bracket:  return LinearGradient(colors: [Color.purple.opacity(0.32), Color.purple.opacity(0.14)],
                                              startPoint: .top, endPoint: .bottom)
        case .function: return LinearGradient(colors: [Color.orange.opacity(0.32), Color.orange.opacity(0.14)],
                                              startPoint: .top, endPoint: .bottom)
        case .action:   return LinearGradient(colors: [Color.red.opacity(0.5), Color.red.opacity(0.28)],
                                              startPoint: .top, endPoint: .bottom)
        case .variable: return LinearGradient(colors: [Color.indigo.opacity(0.4), Color.indigo.opacity(0.18)],
                                              startPoint: .top, endPoint: .bottom)
        }
    }

    private var foregroundColor: Color {
        switch role {
        case .action: return .white
        default: return .primary
        }
    }

    private var strokeColor: Color {
        switch role {
        case .operator: return Color.accentColor.opacity(0.45)
        case .action:   return Color.red.opacity(0.55)
        case .function: return Color.orange.opacity(0.4)
        case .variable: return Color.indigo.opacity(0.4)
        case .bracket:  return Color.purple.opacity(0.35)
        case .letter:   return Color.teal.opacity(0.35)
        default:        return Color.white.opacity(0.08)
        }
    }
}

// MARK: - Mode toggle
// Pill-style segmented switcher used at the top of the keyboard.
struct ModeToggle: View {
    let title: String
    let icon: String?
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon = icon {
                    Image(systemName: icon).font(.caption2)
                }
                Text(title).font(.caption2.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 26)
            .background(
                RoundedRectangle(cornerRadius: DSCorner.pill, style: .continuous)
                    .fill(isActive ? Color.accentColor : Color.white.opacity(0.08))
            )
            .foregroundStyle(isActive ? .white : .primary.opacity(0.8))
            .overlay(
                RoundedRectangle(cornerRadius: DSCorner.pill, style: .continuous)
                    .stroke(isActive ? Color.clear : Color.white.opacity(0.08), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}
