import SwiftUI

// MARK: - History list
// A reverse-chronological list of past solves. Tapping a row re-opens the
// matching mode with the original inputs pre-filled (so the user can
// re-evaluate or just review the result).
struct HistoryView: View {
    @ObservedObject private var store = HistoryStore.shared
    @State private var showClearConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: DSSpacing.s) {
                if store.entries.isEmpty {
                    emptyState
                } else {
                    ForEach(store.entries) { entry in
                        HistoryRow(entry: entry)
                    }
                }
            }
            .padding(.horizontal, DSSpacing.s)
            .padding(.bottom, DSSpacing.m)
        }
        .navigationTitle("历史记录")
        .toolbar {
            if !store.entries.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        showClearConfirm = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                }
            }
        }
        .confirmationDialog(
            "清空所有历史记录?",
            isPresented: $showClearConfirm,
            titleVisibility: .visible
        ) {
            Button("清空", role: .destructive) { store.clear() }
            Button("取消", role: .cancel) { }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: DSSpacing.s) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 28))
                .foregroundStyle(.secondary)
            Text("暂无历史")
                .font(.callout.weight(.medium))
                .foregroundStyle(.secondary)
            Text("求解后会自动记录")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DSSpacing.xl)
    }
}

// MARK: - History row
struct HistoryRow: View {
    let entry: HistoryEntry
    @ObservedObject private var navigator = Navigator.shared

    var body: some View {
        Button {
            // Re-open the original mode. Inputs are not auto-restored because
            // the navigation target is the mode's view, not a "load this entry"
            // state. Future improvement: pass the entry into the ViewModel.
            Haptic.tap()
            navigator.open(.from(entry.mode))
        } label: {
            HStack(spacing: DSSpacing.s) {
                // Mode badge
                ZStack {
                    Circle().fill(entry.mode.tint.opacity(0.18))
                    Image(systemName: entry.mode.symbol)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(entry.mode.tint)
                }
                .frame(width: 28, height: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.summary)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 4) {
                        Image(systemName: entry.isSuccess ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(entry.isSuccess ? .green : .red)
                        Text(entry.timestamp, style: .relative)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, DSSpacing.m)
            .padding(.vertical, DSSpacing.s + 2)
            .background(
                RoundedRectangle(cornerRadius: DSCorner.card, style: .continuous)
                    .fill(Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DSCorner.card, style: .continuous)
                    .stroke(Color.white.opacity(0.05), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack { HistoryView() }
}
