import SwiftUI

// Generic polyline chart. Draws one or more curves on the same axes plus labeled markers.
struct PolylineChartView: View {

    let dataSets: [ChartDataSet]
    let markers: [MarkedPoint]
    let xAxisLabel: String
    let yAxisLabel: String

    init(dataSets: [ChartDataSet],
         markers: [MarkedPoint] = [],
         xAxisLabel: String = "x",
         yAxisLabel: String = "y") {
        self.dataSets = dataSets
        self.markers = markers
        self.xAxisLabel = xAxisLabel
        self.yAxisLabel = yAxisLabel
    }

    var body: some View {
        GeometryReader { geo in
            let bounds = computeBounds(size: geo.size)
            ZStack {
                // Axes (zero lines)
                axisPath(in: geo.size, bounds: bounds)
                    .stroke(Color.gray.opacity(0.4), style: StrokeStyle(lineWidth: 0.5, dash: [3, 2]))
                // Each curve
                ForEach(dataSets) { ds in
                    path(for: ds.points, in: geo.size, bounds: bounds)
                        .stroke(ds.color, style: StrokeStyle(lineWidth: ds.lineWidth, lineJoin: .round))
                }
                // Markers
                ForEach(markers) { m in
                    markerPath(for: m, in: geo.size, bounds: bounds)
                        .fill(m.color)
                    markerLabel(for: m, in: geo.size, bounds: bounds)
                }
            }
        }
        .frame(minHeight: 120)
    }

    // MARK: - Coordinate math

    private func allPoints() -> [ChartPoint] {
        dataSets.flatMap { $0.points }
    }

    private func computeBounds(size: CGSize) -> (xMin: Double, xMax: Double, yMin: Double, yMax: Double) {
        let all = allPoints()
        guard !all.isEmpty else { return (-1, 1, -1, 1) }

        var xMin = all.map { $0.x }.min()!
        var xMax = all.map { $0.x }.max()!
        var yMin = all.map { $0.y }.min()!
        var yMax = all.map { $0.y }.max()!

        // Include markers
        for m in markers {
            xMin = min(xMin, m.x); xMax = max(xMax, m.x)
            yMin = min(yMin, m.y); yMax = max(yMax, m.y)
        }

        if xMin == xMax { xMin -= 1; xMax += 1 }
        if yMin == yMax { yMin -= 1; yMax += 1 }

        // Always include (0,0) in view if the range is reasonable
        if xMin > 0 && xMax < 10 { xMin = 0 }
        if yMin > 0 && yMax < 10 { yMin = 0 }

        // Small padding
        let xPad = (xMax - xMin) * 0.05
        let yPad = (yMax - yMin) * 0.1
        return (xMin - xPad, xMax + xPad, yMin - yPad, yMax + yPad)
    }

    private func project(point: (x: Double, y: Double),
                         in size: CGSize,
                         bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> CGPoint {
        let xRel = (point.x - bounds.xMin) / (bounds.xMax - bounds.xMin)
        // Flip y: in math +y is up, in SwiftUI +y is down
        let yRel = 1 - (point.y - bounds.yMin) / (bounds.yMax - bounds.yMin)
        let pad: CGFloat = 8
        return CGPoint(x: pad + CGFloat(xRel) * (size.width - 2 * pad),
                       y: pad + CGFloat(yRel) * (size.height - 2 * pad))
    }

    private func path(for points: [ChartPoint],
                      in size: CGSize,
                      bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> Path {
        var p = Path()
        for (idx, cp) in points.enumerated() {
            let cg = project(point: (cp.x, cp.y), in: size, bounds: bounds)
            if idx == 0 { p.move(to: cg) } else { p.addLine(to: cg) }
        }
        return p
    }

    private func axisPath(in size: CGSize,
                          bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> Path {
        var p = Path()
        // x-axis (y = 0)
        if bounds.yMin <= 0 && bounds.yMax >= 0 {
            let left = project(point: (bounds.xMin, 0), in: size, bounds: bounds)
            let right = project(point: (bounds.xMax, 0), in: size, bounds: bounds)
            p.move(to: left); p.addLine(to: right)
        }
        // y-axis (x = 0)
        if bounds.xMin <= 0 && bounds.xMax >= 0 {
            let top = project(point: (0, bounds.yMax), in: size, bounds: bounds)
            let bot = project(point: (0, bounds.yMin), in: size, bounds: bounds)
            p.move(to: top); p.addLine(to: bot)
        }
        return p
    }

    private func markerPath(for m: MarkedPoint,
                            in size: CGSize,
                            bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> Path {
        let cg = project(point: (m.x, m.y), in: size, bounds: bounds)
        let r: CGFloat = 4
        var p = Path()
        p.addEllipse(in: CGRect(x: cg.x - r, y: cg.y - r, width: 2 * r, height: 2 * r))
        return p
    }

    private func markerLabel(for m: MarkedPoint,
                             in size: CGSize,
                             bounds: (xMin: Double, xMax: Double, yMin: Double, yMax: Double)) -> some View {
        let cg = project(point: (m.x, m.y), in: size, bounds: bounds)
        return Text(m.label)
            .font(.system(size: 9))
            .foregroundColor(m.color)
            .position(x: cg.x + 16, y: cg.y - 8)
    }
}
