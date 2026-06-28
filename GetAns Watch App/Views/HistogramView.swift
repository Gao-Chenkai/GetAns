import SwiftUI

// MARK: - Histogram
// Equal-width frequency bars. Each bar's x is the bin's midpoint and y is the
// count of values that fell into it. Bars sit edge-to-edge with a thin
// separator so the user reads it as a continuous distribution.
struct HistogramView: View {
    let bins: [HistogramBin]
    let color: Color
    var showCountLabels: Bool = true

    var body: some View {
        GeometryReader { geo in
            let bounds = computeBounds(size: geo.size)
            ZStack(alignment: .topLeading) {
                baseline(in: geo.size, bounds: bounds)
                ForEach(Array(bins.enumerated()), id: \.offset) { idx, b in
                    bar(for: b, index: idx, in: geo.size, bounds: bounds)
                }
            }
        }
        .frame(minHeight: 110)
    }

    // MARK: - Geometry
    private func computeBounds(size: CGSize) -> (xMin: Double, xMax: Double, yMin: Double, yMax: Double) {
        guard !bins.isEmpty else { return (0, 1, 0, 1) }
        let xMin = bins.first!.start
        let xMax = bins.last!.end
        let yMax = max(1, bins.map { $0.count }.max()!)
        return (xMin, xMax, 0, Double(yMax) * 1.15)
    }

    private func projectY(y: Double,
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
    private func baseline(in size: CGSize,
                          bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> some View {
        let y = projectY(y: 0, in: size, bounds: bounds)
        Path { p in
            p.move(to: CGPoint(x: 4, y: y))
            p.addLine(to: CGPoint(x: size.width - 4, y: y))
        }
        .stroke(Color.gray.opacity(0.4),
                style: StrokeStyle(lineWidth: 0.5, dash: [3, 2]))
    }

    @ViewBuilder
    private func bar(for b: HistogramBin,
                     index: Int,
                     in size: CGSize,
                     bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> some View {
        let xLeft = projectX(x: b.start, in: size, bounds: bounds)
        let xRight = projectX(x: b.end, in: size, bounds: bounds)
        let yTop = projectY(y: Double(b.count), in: size, bounds: bounds)
        let yBase = projectY(y: 0, in: size, bounds: bounds)
        let rect = CGRect(
            x: xLeft + 0.5,
            y: yTop,
            width: max(2, xRight - xLeft - 1),
            height: max(1, yBase - yTop)
        )
        let xCenter = (xLeft + xRight) / 2
        let yMid = rect.midY
        ZStack {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(color.opacity(0.85))
            if showCountLabels && rect.height > 12 {
                Text("\(b.count)")
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.primary)
            }
        }
        .frame(width: rect.width, height: rect.height)
        .position(x: xCenter, y: yMid)
    }
}
