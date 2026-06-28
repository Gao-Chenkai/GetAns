# GetAns — WatchOS Equation Solver

A standalone Apple Watch application that solves polynomial equations, systems of equations, rational equations, Diophantine integer equations, and free-form expressions; performs multi-variable polynomial factorization; and provides descriptive statistics and a categorized formula reference with plug-in calculator. Every solver produces a **step-by-step derivation** (递等式) so users can follow the reasoning.

## Quick Start

```bash
# Build with xcodebuild
xcodebuild -scheme "GetAns Watch App" \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' build

# Or open GetAns.xcodeproj in Xcode and choose the "GetAns Watch App" scheme
```

Requirements: watchOS 11.6+ · Swift 5 · SwiftUI

## Seven Solvers

| Mode | Input | Output |
|------|-------|--------|
| Quadratic | `ax² + bx + c = 0` | Two roots + discriminant steps + **parabola chart** with vertex & roots |
| Linear System | `a₁x + b₁y = c₁`, `a₂x + b₂y = c₂` | Unique / infinite / no solution + **two-line chart** with intersection |
| Fractional | `(ax + b) / (x + d) = c` | Root + denominator-check + **hyperbola chart** showing asymptote |
| Free Mode | Any two expressions with 1–3 variables | Numerical root + fraction display |
| Factorization | Multi-variable polynomial (e.g. `x²−y²`, `a²+2ab+b²`) | Factor list + **9-method flowchart** (which strategies fired) |
| Statistics | Multi-column data table (rows × columns) | Per-column descriptive stats + **histogram** + frequency table |
| Diophantine | `ax + by = c` (integer solutions) | General solution formula + filtered sets (all integers / positive / natural / custom range) |

## Reference Tools

| Tool | Description |
|------|-------------|
| Formula Catalog | Categorized cheat-sheet of 30+ math formulas across algebra, geometry, trigonometry, calculus, sequences, and probability. Each formula includes an expression, description, and optional example. |
| Formula Calculator | Plug numeric values into any formula that declares a `FormulaCalculator`. Computes the result inline — no manual equation entry needed. |
| History | Reverse-chronological list of past solves. Tap any entry to re-open the matching solver with original inputs pre-filled. |

## Key Features

- **Step-by-step output.** Every solver produces a `steps: [String]` array. Views render a numbered list.
- **Fraction-first display.** The `Fraction` type uses a continued-fraction algorithm to convert floating-point results into exact rationals.
- **MVVM architecture.** Each solver has its own `ViewModel` holding input, solution, and chart data; Views only bind `@Published` properties.
- **Charts & flowcharts (SwiftUI-native, zero dependencies).** `PolylineChartView` renders curves; `BarChartView`/`HistogramView` for statistics; `FlowChartView` shows which factorization strategies fired.
- **Custom on-watch keyboard with haptic feedback.** Color-coded keys (numbers gray, operators blue, letters teal, functions orange, action keys red). Three layouts (digits / letters / functions). `WKInterfaceDevice.play(_:)` haptics on every tap.
- **Symbolic polynomial engine.** Nine factorization strategies: GCF, difference/sum of squares/cubes, perfect-square recognition, single-variable quadratic, cross-multiplication, principal-variable method, grouping, substitution, and term-adding.
- **App Intents + deep links.** Siri / Shortcuts support via `GetAnsIntents`. Tap a watch-face widget or speak a phrase to jump directly into any solver. Deep-link URL scheme: `getans://<mode>`.
- **History with re-open.** Past solves stored locally. Tapping a history entry re-opens the solver with the original inputs pre-filled.
- **Formula calculator.** Each formula in the reference catalog can optionally carry a `FormulaCalculator` — plug numbers into labeled fields and get the computed result without manual equation setup.

## Project Layout

```
GetAns/
├── GetAns Watch App/
│   ├── App/
│   │   └── GetAnsApp.swift                 # @main entry
│   ├── Helpers/
│   │   ├── GetAnsIntents.swift             # Siri / Shortcuts App Intents
│   │   └── KeyboardHelpers.swift           # Haptic + KeyButton + ModeToggle
│   ├── Models/
│   │   ├── ChartModels.swift               # ChartPoint / MarkedPoint / ChartDataSet
│   │   ├── Formula.swift                   # Formula + FormulaCalculator types
│   │   ├── FormulaCatalog.swift            # 30+ built-in math formulas
│   │   ├── Fraction.swift                  # Exact rational arithmetic (Int64)
│   │   ├── HistoryEntry.swift              # SolverModeType + persisted entry model
│   │   ├── MathExpression.swift            # Shunting-Yard tokenizer + evaluator
│   │   ├── Polynomial.swift                # MultiVarPolynomial + factorizeWithSteps()
│   │   └── PolynomialParser.swift          # String → MultiVarPolynomial parser
│   ├── Shared/
│   │   ├── LastSolveSnapshot.swift         # Watch-face complication state
│   │   └── SharedStore.swift               # Widget / complication data store
│   ├── Solvers/
│   │   ├── EquationSolver.swift            # Quadratic / Linear / Fractional solver + steps
│   │   ├── FreeModeSolver.swift            # Grid-search + Newton-Raphson + gradient descent
│   │   └── StatisticsSolver.swift          # Descriptive stats + histogram + frequency
│   ├── Stores/
│   │   ├── HistoryStore.swift              # Persisted solve history (reverse-chronological)
│   │   ├── IntentBridge.swift              # Bridges App Intents params → ViewModels
│   │   └── Navigator.swift                 # Central NavigationStack routing
│   ├── ViewModels/
│   │   ├── DiophantineViewModel.swift      # ax + by = c integer-solution VM
│   │   ├── FactorizationViewModel.swift
│   │   ├── FractionalViewModel.swift
│   │   ├── FreeModeViewModel.swift
│   │   ├── LinearSystemViewModel.swift
│   │   ├── QuadraticViewModel.swift
│   │   └── StatisticsViewModel.swift       # Multi-column table input + analysis VM
│   └── Views/
│       ├── BarChartView.swift              # Bar chart for statistics
│       ├── ContentView.swift               # Root navigation with all modes + tools
│       ├── DiophantineView.swift           # Integer-equation UI
│       ├── FactorizationView.swift
│       ├── FlowChartView.swift             # Vertical strategy-chain flowchart
│       ├── FormulaCalculatorView.swift     # Plug-in number calculator
│       ├── FormulaDetailView.swift         # Single formula detail
│       ├── FormulaView.swift               # Category-grouped formula browser
│       ├── FractionalEquationView.swift
│       ├── FreeEquationView.swift
│       ├── HistogramView.swift             # Frequency-distribution histogram
│       ├── HistoryView.swift               # Past-solve list with re-open
│       ├── LinearSystemView.swift
│       ├── PolylineChartView.swift         # Generic multi-line chart
│       ├── QuadraticEquationView.swift
│       └── StatisticsView.swift            # Multi-column stats + frequency analyzer
└── GetAns.xcodeproj/
```

## License

Internal project.
