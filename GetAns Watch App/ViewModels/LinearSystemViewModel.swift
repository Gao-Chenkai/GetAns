import Foundation
import SwiftUI
import Combine

// ViewModel for the 2×2 linear system. Computes two lines (a₁x + b₁y = c₁ and
// a₂x + b₂y = c₂) for the chart, marking their intersection (x, y) when unique.
@MainActor
final class LinearSystemViewModel: ObservableObject {

    @Published var a1Text: String = ""
    @Published var b1Text: String = ""
    @Published var c1Text: String = ""
    @Published var a2Text: String = ""
    @Published var b2Text: String = ""
    @Published var c2Text: String = ""
    @Published var solution: LinearSystemSolution? = nil

    @Published var line1Points: [ChartPoint] = []
    @Published var line2Points: [ChartPoint] = []
    @Published var intersection: MarkedPoint? = nil

    func solve() {
        guard let a1 = Double(a1Text), let b1 = Double(b1Text), let c1 = Double(c1Text),
              let a2 = Double(a2Text), let b2 = Double(b2Text), let c2 = Double(c2Text) else {
            solution = LinearSystemSolution(x: nil, y: nil, description: "请输入有效的数字", steps: [])
            line1Points = []; line2Points = []; intersection = nil
            HistoryStore.shared.add(
                HistorySnapshot.linearSystem(
                    a1: a1Text, b1: b1Text, c1: c1Text,
                    a2: a2Text, b2: b2Text, c2: c2Text,
                    sol: solution!
                )
            )
            return
        }
        let sol = EquationSolver.solveLinearSystem(a1: a1, b1: b1, c1: c1, a2: a2, b2: b2, c2: c2)
        solution = sol
        generateChart(a1: a1, b1: b1, c1: c1, a2: a2, b2: b2, c2: c2, sol: sol)
        HistoryStore.shared.add(
            HistorySnapshot.linearSystem(
                a1: a1Text, b1: b1Text, c1: c1Text,
                a2: a2Text, b2: b2Text, c2: c2Text,
                sol: sol
            )
        )
    }

    private func generateChart(a1: Double, b1: Double, c1: Double,
                               a2: Double, b2: Double, c2: Double,
                               sol: LinearSystemSolution) {
        // Decide a plotting window around the intersection (if any) or around origin.
        let cx = sol.x ?? 0
        let cy = sol.y ?? 0
        let span: Double = max(5, max(abs(cx), abs(cy)) + 3)
        let xMin = cx - span, xMax = cx + span
        let n = 40

        line1Points = linePoints(a: a1, b: b1, c: c1, xMin: xMin, xMax: xMax, n: n)
        line2Points = linePoints(a: a2, b: b2, c: c2, xMin: xMin, xMax: xMax, n: n)

        if let x = sol.x, let y = sol.y {
            intersection = MarkedPoint(x: x, y: y, label: "交点", color: .green)
        } else {
            intersection = nil
        }
    }

    // Given ax + by = c, return points (x, y) by solving y = (c - ax)/b (or x = (c - by)/a).
    private func linePoints(a: Double, b: Double, c: Double,
                            xMin: Double, xMax: Double, n: Int) -> [ChartPoint] {
        var pts: [ChartPoint] = []
        if abs(b) > 1e-12 {
            for i in 0...n {
                let t = Double(i) / Double(n)
                let x = xMin + t * (xMax - xMin)
                let y = (c - a * x) / b
                pts.append(ChartPoint(x: x, y: y))
            }
        } else if abs(a) > 1e-12 {
            // Vertical line x = c/a — emit two points (constant x across y-range)
            let x = c / a
            let yMin: Double = -10, yMax: Double = 10
            for i in 0...n {
                let t = Double(i) / Double(n)
                let y = yMin + t * (yMax - yMin)
                pts.append(ChartPoint(x: x, y: y))
            }
        }
        return pts
    }
}
