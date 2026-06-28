import Foundation
import SwiftUI

// MARK: - Formula
// A single cheat-sheet entry: a short name, a math expression, and a one-line
// explanation. The `category` groups them on the formula browser. The
// `calculator` (when present) lets the user plug numbers in and get a result.
struct Formula: Identifiable, Hashable {
    let id = UUID()
    let category: Category
    let name: String
    let expression: String
    let description: String
    let example: String?
    let calculator: FormulaCalculator?

    init(category: Category,
         name: String,
         expression: String,
         description: String,
         example: String? = nil,
         calculator: FormulaCalculator? = nil) {
        self.category = category
        self.name = name
        self.expression = expression
        self.description = description
        self.example = example
        self.calculator = calculator
    }

    enum Category: String, CaseIterable, Identifiable, Hashable {
        case algebra       = "代数"
        case geometry      = "几何"
        case trigonometry  = "三角"
        case calculus      = "微积分"
        case sequence      = "数列"
        case probability   = "概率"

        var id: String { rawValue }

        var symbol: String {
            switch self {
            case .algebra:      return "function"
            case .geometry:     return "circle.grid.cross"
            case .trigonometry: return "arrow.triangle.turn.up.right.diamond"
            case .calculus:     return "integral"
            case .sequence:     return "list.number"
            case .probability:  return "dice"
            }
        }

        var tint: Color {
            switch self {
            case .algebra:      return .blue
            case .geometry:     return .green
            case .trigonometry: return .purple
            case .calculus:     return .orange
            case .sequence:     return .teal
            case .probability:  return .indigo
            }
        }
    }

    // Custom Hashable: ignore `calculator` because it holds a closure.
    static func == (lhs: Formula, rhs: Formula) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

// MARK: - FormulaCalculator
// Lightweight input → output spec for a Formula. The `compute` closure receives
// the user's input keyed by `Field.id` and returns the output also keyed by
// `Field.id`, or `nil` if the inputs don't produce a valid answer
// (e.g., dividing by zero, negative under a square root).
struct FormulaCalculator {
    struct Field: Identifiable, Hashable {
        let id: String          // key used inside compute closure
        let label: String       // visible label ("a", "b₁", …)
        let placeholder: String // input hint
    }

    let inputs: [Field]
    let outputs: [Field]
    let compute: (_ inputs: [String: Double]) -> [String: Double]?
}
