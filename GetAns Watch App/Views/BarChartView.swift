import SwiftUI

// MARK: - Bar chart
// One rectangle per data point, scaled from the y=0 baseline. Designed to look
// clean on a small watch face: thin separators, accent color, top-of-bar value
// label kept off unless `showValueLabels` is true (labels are easy to clip on
// 40mm screens).
struct BarChartView: View {
    let points: [ChartPoint]
    let color: Color
    var showValueLabels: Bool = true

    var body: some View {
        GeometryReader { geo in
            let bounds = computeBounds(size: geo.size)
            ZStack(alignment: .topLeading) {
                // Baseline (y = 0) when in range
                if bounds.yMin <= 0 && bounds.yMax >= 0 {
                    let y = project(y: 0, in: geo.size, bounds: bounds)
                    Path { p in
                        p.move(to: CGPoint(x: 4, y: y))
                        p.addLine(to: CGPoint(x: geo.size.width - 4, y: y))
                    }
                    .stroke(Color.gray.opacity(0.4),
                            style: StrokeStyle(lineWidth: 0.5, dash: [3, 2]))
                }
                // Bars
                ForEach(Array(points.enumerated()), id: \.offset) { idx, p in
                    barRect(for: p, index: idx, in: geo.size, bounds: bounds)
                }
            }
        }
        .frame(minHeight: 110)
    }

    // MARK: - Geometry
    private func computeBounds(size: CGSize) -> (xMin: Double, xMax: Double, yMin: Double, yMax: Double) {
        guard !points.isEmpty else { return (-0.5, 0.5, 0, 1) }
        let xs = points.map { $0.x }
        let ys = points.map { $0.y }
        var xMin = xs.min()!
        var xMax = xs.max()!
        let yMin = min(0, ys.min()!)
        var yMax = ys.max()!
        if xMin == xMax { xMin -= 0.5; xMax += 0.5 }
        if yMin == yMax { yMax = yMin + 1 }
        let pad = (yMax - yMin) * 0.1
        return (xMin - 0.5, xMax + 0.5, yMin - pad, yMax + pad)
    }

    private func project(y: Double,
                         in size: CGSize,
                         bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> CGFloat {
        let rel = 1 - (y - bounds.yMin) / (bounds.yMax - bounds.yMin)
        let pad: CGFloat = 4
        return pad + CGFloat(rel) * (size.height - 2 * pad)
    }

    private func projectX(x: Double,
                          in size: CGSize,
                          bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> CGFloat {
        let rel = (x - bounds.xMin) / (bounds.xMax - bounds.xMin)
        let pad: CGFloat = 4
        return pad + CGFloat(rel) * (size.width - 2 * pad)
    }

    @ViewBuilder
    private func barRect(for p: ChartPoint,
                         index: Int,
                         in size: CGSize,
                         bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> some View {
        // x is the bar's index center; each bar covers ±0.4 of that index.
        let xCenter = projectX(x: p.x, in: size, bounds: bounds)
        let xLeft = projectX(x: p.x - 0.4, in: size, bounds: bounds)
        let xRight = projectX(x: p.x + 0.4, in: size, bounds: bounds)
        let yTop = project(y: p.y, in: size, bounds: bounds)
        let yBase = project(y: 0, in: size, bounds: bounds)
        let rect = CGRect(
            x: xLeft,
            y: min(yTop, yBase),
            width: max(2, xRight - xLeft),
            height: max(1, abs(yBase - yTop))
        )
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(color.opacity(0.85))
            if showValueLabels && rect.height > 14 {
                Text(format(p.y))
                    .font(.system(size: 7, design: .monospaced).weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .padding(.top, 1)
            }
        }
        .frame(width: rect.width, height: rect.height, alignment: .top)
        .position(x: xCenter, y: rect.midY)
    }

    private func format(_ v: Double) -> String {
        if v.rounded() == v && abs(v) < 1e6 { return String(format: "%.0f", v) }
        return String(format: "%.1f", v)
    }
}
