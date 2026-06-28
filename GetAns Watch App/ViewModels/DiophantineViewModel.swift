import Foundation
import SwiftUI
import Combine

// ViewModel for linear Diophantine equation ax + by = c.
// Supports four solution types: all integers, positive integers, natural numbers, and a custom range.
@MainActor
final class DiophantineViewModel: ObservableObject {

    @Published var aText: String = ""
    @Published var bText: String = ""
    @Published var cText: String = ""

    @Published var solType: DiophantineSolType = .allIntegers
    @Published var xMinText: String = ""
    @Published var xMaxText: String = ""
    @Published var yMinText: String = ""
    @Published var yMaxText: String = ""

    @Published var solution: DiophantineSolution? = nil

    var solTypeIndex: Int {
        get {
            switch solType {
            case .allIntegers:       return 0
            case .positiveIntegers:  return 1
            case .naturalNumbers:    return 2
            case .range:             return 3
            }
        }
        set {
            switch newValue {
            case 1:  solType = .positiveIntegers
            case 2:  solType = .naturalNumbers
            case 3:  solType = .range(xMin: Int(xMinText) ?? 0, xMax: Int(xMaxText) ?? 100, yMin: Int(yMinText) ?? 0, yMax: Int(yMaxText) ?? 100)
            default: solType = .allIntegers
            }
        }
    }

    var showRangeFields: Bool {
        if case .range = solType { return true }
        return false
    }

    func solve() {
        guard let a = Int(aText), let b = Int(bText), let c = Int(cText) else {
            solution = DiophantineSolution(hasSolution: false, description: "请输入有效的整数", steps: [],
                                           generalX: nil, generalY: nil, sampleSolutions: [])
            let entry = HistorySnapshot.diophantine(a: aText, b: bText, c: cText, solType: solTypeName, sol: solution!)
            HistoryStore.shared.add(entry)
            return
        }

        // Update range if selected
        var finalSolType = solType
        if case .range = finalSolType {
            let xMin = Int(xMinText) ?? 0
            let xMax = Int(xMaxText) ?? 100
            let yMin = Int(yMinText) ?? 0
            let yMax = Int(yMaxText) ?? 100
            finalSolType = .range(xMin: xMin, xMax: xMax, yMin: yMin, yMax: yMax)
        }

        let sol = EquationSolver.solveDiophantine(a: a, b: b, c: c, solType: finalSolType)
        solution = sol

        let entry = HistorySnapshot.diophantine(a: aText, b: bText, c: cText, solType: solTypeName, sol: sol)
        HistoryStore.shared.add(entry)
    }

    private var solTypeName: String {
        switch solType {
        case .allIntegers:      return "整数"
        case .positiveIntegers: return "正整数"
        case .naturalNumbers:   return "自然数"
        case .range:            return "取值范围"
        }
    }
}
