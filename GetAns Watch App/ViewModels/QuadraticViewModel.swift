import Foundation
import SwiftUI
import Combine

// ViewModel for ax² + bx + c = 0. Owns input state, computes solution, and generates
// curve points (y = ax² + bx + c) with marked roots for the chart.
@MainActor
final class QuadraticViewModel: ObservableObject {

    @Published var aText: String = ""
    @Published var bText: String = ""
    @Published var cText: String = ""
    @Published var solution: QuadraticSolution? = nil

    // Chart data — published so the view can bind
    @Published var curvePoints: [ChartPoint] = []
    @Published var rootMarkers: [MarkedPoint] = []
    @Published var vertexMarker: MarkedPoint? = nil

    func solve() {
        guard let a = Double(aText), let b = Double(bText), let c = Double(cText) else {
            solution = QuadraticSolution(
                x1: nil, x2: nil,
                description: "请输入有效的数字",
                steps: []
            )
            curvePoints = []; rootMarkers = []; vertexMarker = nil
            HistoryStore.shared.add(
                HistorySnapshot.quadratic(a: aText, b: bText, c: cText, sol: solution!)
            )
            return
        }
        let sol = EquationSolver.solveQuadratic(a: a, b: b, c: c)
        solution = sol
        generateChart(a: a, b: b, c: c, sol: sol)
        HistoryStore.shared.add(
            HistorySnapshot.quadratic(a: aText, b: bText, c: cText, sol: sol)
        )
    }

    private func generateChart(a: Double, b: Double, c: Double, sol: QuadraticSolution) {
        // Determine an x-range that includes both roots (or centered on vertex if no real roots)
        var xMin: Double, xMax: Double
        if let x1 = sol.x1, let x2 = sol.x2 {
            xMin = min(x1, x2) - 2
            xMax = max(x1, x2) + 2
        } else {
            // No real roots — center on vertex x = -b/2a
            let vx = a != 0 ? -b / (2 * a) : 0
            xMin = vx - 5; xMax = vx + 5
        }
        // Guard degenerate case
        if a == 0 {
            curvePoints = []; rootMarkers = []; vertexMarker = nil
            return
        }

        let n = 80
        var pts: [ChartPoint] = []
        for i in 0...n {
            let t = Double(i) / Double(n)
            let x = xMin + t * (xMax - xMin)
            let y = a * x * x + b * x + c
            pts.append(ChartPoint(x: x, y: y))
        }
        curvePoints = pts

        // Roots
        var markers: [MarkedPoint] = []
        if let x1 = sol.x1, let x2 = sol.x2 {
            markers.append(MarkedPoint(x: x1, y: 0, label: "x₁", color: .green))
            if x1 != x2 {
                markers.append(MarkedPoint(x: x2, y: 0, label: "x₂", color: .green))
            }
        }
        rootMarkers = markers

        // Vertex
        let vx = -b / (2 * a)
        let vy = a * vx * vx + b * vx + c
        vertexMarker = MarkedPoint(x: vx, y: vy, label: "顶点", color: .orange)
    }
}
