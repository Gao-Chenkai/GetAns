import SwiftUI

// Vertical process / flowchart: a list of labeled boxes connected by arrows.
// Each node has a title and an "active" flag (active nodes get a highlighted color).
struct FlowNode: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let isActive: Bool
}

struct FlowChartView: View {

    let nodes: [FlowNode]
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.blue)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(nodes.enumerated()), id: \.offset) { idx, node in
                    HStack(spacing: 4) {
                        // Step number
                        Text("\(idx + 1)")
                            .font(.caption2)
                            .foregroundColor(node.isActive ? .white : .secondary)
                            .frame(width: 18, height: 18)
                            .background(
                                Circle()
                                    .fill(node.isActive ? Color.blue : Color.gray.opacity(0.4))
                            )
                        // Box
                        Text(node.title)
                            .font(.caption2)
                            .foregroundColor(node.isActive ? .white : .primary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(node.isActive ? Color.blue.opacity(0.8) : Color.gray.opacity(0.2))
                            )
                    }
                    // Arrow connector (except after last node)
                    if idx < nodes.count - 1 {
                        Image(systemName: "arrowtriangle.down.fill")
                            .font(.system(size: 8))
                            .foregroundColor(.gray.opacity(0.5))
                            .padding(.leading, 7)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
