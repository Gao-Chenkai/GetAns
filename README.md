# GetAns — WatchOS Equation Solver

A standalone Apple Watch application that solves polynomial equations, systems of equations, and rational equations, plus free-form symbolic expression solving and multi-variable polynomial factorization. Every mode outputs a **step-by-step derivation** (递等式) so users can follow the reasoning.

## Quick Start

```bash
# Build with xcodebuild
xcodebuild -scheme "GetAns Watch App" \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' build

# Or open GetAns.xcodeproj in Xcode and choose the "GetAns Watch App" scheme
```

Requirements: watchOS 11.6+ · Swift 5 · SwiftUI

## Five Modes

| Mode | Input | Output |
|------|-------|--------|
| Quadratic | `ax² + bx + c = 0` | Two roots + discriminant steps + **parabola chart** with vertex & roots |
| Linear System | `a₁x + b₁y = c₁`, `a₂x + b₂y = c₂` | Unique / infinite / no solution + **two-line chart** with intersection |
| Fractional | `(ax + b) / (x + d) = c` | Root + denominator-check + **hyperbola chart** showing asymptote |
| Free Mode | Any two expressions with 1–3 variables | Numerical root + fraction display |
| Factorization | Multi-variable polynomial (e.g. `x^2-y^2`, `a^2+2ab+b^2`) | Factor list + **7-method flowchart** (which strategies fired) |

## Key Features

- **Step-by-step output.** Every solver produces a `steps: [String]` array. Views render a numbered list.
- **Fraction-first display.** The `Fraction` type uses a continued-fraction algorithm to convert floating-point results into exact rationals.
- **MVVM architecture.** Five `XxxViewModel` classes hold input, solution, and chart data; Views only bind `@Published` properties.
- **Charts & flowcharts (SwiftUI-native, zero dependencies).** `PolylineChartView` renders curves; `FlowChartView` shows which factorization strategies fired.
- **Custom on-watch keyboard with haptic feedback.** Color-coded keys (numbers gray, operators blue, letters teal, functions orange, action keys red). Three layouts (digits / letters / functions) on the free-mode keyboard. `WKInterfaceDevice.play()` haptics on every tap.
- **Symbolic polynomial engine.** The `MultiVarPolynomial` type implements seven factorization strategies (GCF, formulas, cross-multiplication, grouping, substitution, grouping-by-degree, and term-adding).

## Project Layout

```
GetAns/
├── GetAns Watch App/
│   ├── GetAnsApp.swift                 # @main entry
│   ├── ContentView.swift               # Root navigation (5-item List)
│   ├── EquationSolver.swift            # Quadratic / Linear / Fractional solver + steps
│   ├── QuadraticEquationView.swift     # UI for ax²+bx+c=0
│   ├── LinearSystemView.swift          # UI for 2×2 system
│   ├── FractionalEquationView.swift    # UI for (ax+b)/(x+d)=c
│   ├── FreeEquationView.swift          # Free-mode UI + SymbolKeyboard
│   ├── FactorizationView.swift         # Factorization UI + PolyKeyboard
│   ├── MathExpression.swift            # Shunting-Yard tokenizer + evaluator
│   ├── FreeModeSolver.swift            # Grid-search + Newton-Raphson + gradient descent
│   ├── Polynomial.swift                # MultiVarPolynomial + factorizeWithSteps()
│   ├── PolynomialParser.swift          # String → PolyItem parser
│   ├── Fraction.swift                  # Exact rational arithmetic
│   │
│   ├── QuadraticViewModel.swift        # MVVM: input + solve + chart points
│   ├── LinearSystemViewModel.swift     # MVVM
│   ├── FractionalViewModel.swift       # MVVM
│   ├── FreeModeViewModel.swift         # MVVM
│   ├── FactorizationViewModel.swift    # MVVM
│   │
│   ├── ChartModels.swift               # ChartPoint / MarkedPoint / ChartDataSet
│   ├── PolylineChartView.swift         # Generic multi-line chart (SwiftUI)
│   ├── FlowChartView.swift             # Vertical strategy-chain flowchart
│   ├── KeyboardHelpers.swift           # Haptic + KeyButton + ModeToggle (shared)
│   └── Assets.xcassets/
└── GetAns.xcodeproj/
```

## License

Internal project.
