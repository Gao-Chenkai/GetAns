import Foundation
import SwiftUI
import Combine

// ViewModel for (ax + b) / (x + d) = c. Generates curve points for the left-hand
// rational function and a horizontal line y = constant; marks the root x.
@MainActor
final class FractionalViewModel: ObservableObject {

    @Published var aText: String = ""
    @Published var bText: String = ""
    @Published var dText: String = ""
    @Published var cText: String = ""
    @Published var solution: FractionalSolution? = nil

    @Published var curvePoints: [ChartPoint] = []
    @Published var constantLine: [ChartPoint] = []
    @Published var rootMarker: MarkedPoint? = nil
    @Published var asymptoteMarker: MarkedPoint? = nil

    func solve() {
        guard let a = Double(aText), let b = Double(bText),
              let d = Double(dText), let c = Double(cText) else {
            solution = FractionalSolution(x: nil, description: "请输入有效的数字", isValid: false, steps: [])
            curvePoints = []; constantLine = []; rootMarker = nil; asymptoteMarker = nil
            HistoryStore.shared.add(
                HistorySnapshot.fractional(a: aText, b: bText, d: dText, c: cText, sol: solution!)
            )
            return
        }
        let sol = EquationSolver.solveFractional(numeratorA: a, numeratorB: b, denominator: d, constant: c)
        solution = sol
        generateChart(a: a, b: b, d: d, c: c, sol: sol)
        HistoryStore.shared.add(
            HistorySnapshot.fractional(a: aText, b: bText, d: dText, c: cText, sol: sol)
        )
    }

    private func generateChart(a: Double, b: Double, d: Double, c: Double, sol: FractionalSolution) {
        // Plot y = (a x + b)/(x + d). There is a vertical asymptote at x = -d.
        let vert = -d

        // Choose x-range: around the root (if any), and always include the asymptote
        var xMin: Double, xMax: Double
        if let rx = sol.x {
            xMin = min(rx, vert) - 3
            xMax = max(rx, vert) + 3
        } else {
            xMin = vert - 5; xMax = vert + 5
        }

        // Build curve in two pieces to avoid drawing through the asymptote
        let n = 60
        var pts: [ChartPoint] = []
        for side in 0...1 {
            let lo = side == 0 ? xMin : vert + 1e-9
            let hi = side == 0 ? vert - 1e-9 : xMax
            for i in 0...n {
                let t = Double(i) / Double(n)
                let x = lo + t * (hi - lo)
                let denom = x + d
                if abs(denom) < 1e-9 { continue }
                let y = (a * x + b) / denom
                if y.isFinite { pts.append(ChartPoint(x: x, y: y)) }
            }
        }
        curvePoints = pts

        constantLine = [ChartPoint(x: xMin, y: c), ChartPoint(x: xMax, y: c)]

        if let rx = sol.x, sol.isValid {
            rootMarker = MarkedPoint(x: rx, y: c, label: "解", color: .green)
        } else {
            rootMarker = nil
        }
        asymptoteMarker = MarkedPoint(x: vert, y: 0, label: "渐近线 x = -d", color: .red)
    }
}
