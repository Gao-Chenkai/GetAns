import Foundation
import SwiftUI

// MARK: - Shared chart primitives (used by all chart views)

struct ChartPoint: Identifiable, Equatable {
    let id = UUID()
    let x: Double
    let y: Double
}

struct MarkedPoint: Identifiable, Equatable {
    let id = UUID()
    let x: Double
    let y: Double
    let label: String
    let color: Color
}

struct ChartDataSet: Identifiable, Equatable {
    let id = UUID()
    let points: [ChartPoint]
    let color: Color
    let lineWidth: CGFloat
}
