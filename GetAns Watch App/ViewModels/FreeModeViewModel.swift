import Foundation
import SwiftUI
import Combine

// ViewModel for the free-form expression solver. Owns two expression strings and a
// comma-separated variable list; delegates math to MathExpression + FreeModeSolver.
@MainActor
final class FreeModeViewModel: ObservableObject {

    @Published var leftExpression: String = ""
    @Published var rightExpression: String = ""
    @Published var variablesText: String = "x"
    @Published var result: FreeModeResult? = nil

    func solve() {
        let vars = variablesText.split(separator: ",").map {
            String($0).trimmingCharacters(in: .whitespaces)
        }
        let sol = FreeModeSolver.solve(
            leftExpression: leftExpression,
            rightExpression: rightExpression,
            variables: vars
        )
        result = sol
        HistoryStore.shared.add(
            HistorySnapshot.free(
                left: leftExpression,
                right: rightExpression,
                variables: variablesText,
                sol: sol
            )
        )
    }
}
