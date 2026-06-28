import Foundation
import SwiftUI
import Combine

// MARK: - Intent bridge
// Lets App Intents (Siri / Shortcuts) hand off parameters to ViewModels that
// are created lazily inside a SwiftUI view. When an intent runs:
//   1. The bridge sets pendingInputs for the target mode
//   2. The corresponding View's .task reads and clears them on appear
//   3. The ViewModel picks up the values and triggers an auto-solve
//
// This pattern keeps the View's `@StateObject` lifecycle intact while still
// allowing external triggers.
@MainActor
final class IntentBridge: ObservableObject {
    static let shared = IntentBridge()

    struct QuadraticPending: Equatable {
        let a: Double
        let b: Double
        let c: Double
    }

    @Published var pendingQuadratic: QuadraticPending? = nil

    func openQuadratic(a: Double, b: Double, c: Double) {
        pendingQuadratic = QuadraticPending(a: a, b: b, c: c)
        Navigator.shared.open(.quadratic)
    }

    func consumeQuadratic() -> QuadraticPending? {
        let v = pendingQuadratic
        pendingQuadratic = nil
        return v
    }
}
