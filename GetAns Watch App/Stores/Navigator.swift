import Foundation
import SwiftUI
import Combine

// MARK: - Navigator
// A shared navigation path that lets:
//   1. ContentView own the NavigationStack
//   2. SwiftUI views push new screens
//   3. App Intents (Siri / Shortcuts) push new screens from outside the UI
//
// Because watchOS App Intents run in a separate process from the running app,
// the only reliable way to "open a screen" is to mutate shared state that the
// foreground SwiftUI view is observing.
@MainActor
final class Navigator: ObservableObject {
    static let shared = Navigator()

    // Pages that App Intents can target.
    enum Page: Hashable {
        case quadratic
        case linearSystem
        case fractional
        case free
        case factorization
        case statistics
        case diophantine
        case history
        case formulas
        case formulaDetail(Formula)
        case formulaCalculator(Formula)

        // SolverModeType → Page
        static func from(_ mode: SolverModeType) -> Page {
            switch mode {
            case .quadratic:     return .quadratic
            case .linearSystem:  return .linearSystem
            case .fractional:    return .fractional
            case .free:          return .free
            case .factorization: return .factorization
            case .statistics:    return .statistics
            case .diophantine:   return .diophantine
            }
        }
    }

    @Published var path = NavigationPath()

    func open(_ page: Page) {
        path.append(page)
    }

    func popToRoot() {
        path = NavigationPath()
    }
}
