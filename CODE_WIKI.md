# CODE_WIKI — Technical Reference

This file documents the **internal architecture, APIs, and conventions** of the GetAns Watch App. It is the primary reference for developers modifying the solver engine, the UI layer, or the polynomial parser.

---

## 0. Layer Map

```
┌────────────────────────────────────────────────────────────┐
│ Views (SwiftUI)                                            │
│   QuadraticEquationView · LinearSystemView · Fractional…   │
│   FreeEquationView · FactorizationView                     │
│   — embed PolylineChartView / FlowChartView for output     │
│   — embed SymbolKeyboard / PolyKeyboard for input          │
└┬──────────────────────────────────────────────────────────┬┘
 │  @StateObject + $vm.text bindings                        │
 └──────────────────────────────────────────────────────────┘
                  ▼
┌────────────────────────────────────────────────────────────┐
│ ViewModels (@MainActor ObservableObject)                   │
│   QuadraticViewModel · LinearSystemViewModel ·             │
│   FractionalViewModel · FreeModeViewModel ·                │
│   FactorizationViewModel                                   │
│   — @Published input strings                               │
│   — @Published solution struct / factors / steps           │
│   — @Published chart sampling (ChartPoint, MarkedPoint)    │
└┬──────────────────────────────────────────────────────────┬┘
 │  pure function calls into Model layer                     │
 └──────────────────────────────────────────────────────────┘
                  ▼
┌────────────────────────────────────────────────────────────┐
│ Model / Algorithms (stateless)                              │
│   EquationSolver — quadratic, linear-system, fractional    │
│   FreeModeSolver — grid-search · Newton · gradient descent │
│   Polynomial — MultiVarPolynomial.factorizeWithSteps()     │
│   PolynomialParser — String → MultiVarPolynomial           │
│   MathExpression — Shunting-Yard parser + Double evaluator │
│   Fraction — rational arithmetic                           │
│   ChartModels — ChartPoint / MarkedPoint / ChartDataSet    │
│   KeyboardHelpers — Haptic (WKInterfaceDevice) + KeyButton │
└────────────────────────────────────────────────────────────┘
```

---

## 1. Core Type: `Fraction`

**File:** [Fraction.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/Fraction.swift)

```swift
struct Fraction: Equatable {
    let numerator: Int64
    let denominator: Int64
    // Auto-normalized: GCD-reduced, denominator > 0
}
```

**Key methods:**

- `Fraction.fromDouble(_:maxDenominator:)` — Continued-fraction algorithm, max denominator `10_000`. Used to convert floating-point solver outputs into readable fractions (e.g. `0.666... → 2/3`).
- `display` — Returns `"3/4"` or `"3"` (when denominator == 1).
- Operators `+`, `-`, `*`, `/` (plus unary `-` and mixed `* Int64`) — all produce normalized fractions.

**Watch-out:** `Int64` overflow is a real risk when chaining multiplications. The polynomial engine uses `Fraction` for coefficients internally; keep inputs below ~10^6 to avoid overflow in deep factorizations.

---

## 2. Three Standalone Equation Solvers

**File:** [EquationSolver.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/EquationSolver.swift)

All three solvers share the same pattern: return a struct containing the numeric result, a description, and a **steps array** that the UI renders as a numbered list. Their companion ViewModels (§5) also generate chart points for display.

### 2.1 Quadratic — `EquationSolver.solveQuadratic(a:b:c:)`

```
Return: QuadraticSolution { x1, x2, description, steps: [String] }
```

**Algorithm:**

1. Guard `a != 0` (otherwise degenerates to linear).
2. Compute Δ = b² − 4·a·c.
3. Three branches:
   - **Δ > 0** — Two distinct real roots via the quadratic formula `x = (−b ± √Δ) / 2a`.
   - **Δ == 0** — One repeated root `x = −b / (2a)`.
   - **Δ < 0** — No real roots (only the complex case is noted in the step text).

**Chart (QuadraticViewModel):** Samples 80 points around ±2 units of the roots/vertex. Marks the two roots (green) and the vertex (orange).

**Steps sample** — The `steps` array enumerates: the equation line, coefficient line, Δ formula, Δ substitution, Δ evaluation, the case classification, the formula, and the two evaluated roots. Numbers are formatted to 4 decimals for readability.

### 2.2 Linear System — `EquationSolver.solveLinearSystem(a1:b1:c1:a2:b2:c2:)`

```
Return: LinearSystemSolution { x, y, description, steps: [String] }
```

**Algorithm (Cramer's rule):**

1. `D = a₁·b₂ − a₂·b₁`
2. If `D == 0`:
   - Check `a₁·c₂ − a₂·c₁`. If also zero → infinitely many solutions.
   - Otherwise → inconsistent, no solution.
3. Otherwise:
   - `Dx = c₁·b₂ − c₂·b₁`, `Dy = a₁·c₂ − a₂·c₁`
   - `x = Dx / D`, `y = Dy / D`
4. Final verification step: substitute back and print `a₁·x + b₁·y` vs `c₁`.

**Chart (LinearSystemViewModel):** Each equation rendered as `y = (c − a·x) / b` sampled over a ±span window centered on the intersection. Vertical lines (`b == 0`) rendered by sweeping y instead. Intersection point highlighted green.

### 2.3 Fractional — `EquationSolver.solveFractional(numeratorA:numeratorB:denominator:constant:)`

Solves `(a·x + b) / (x + d) = c`.

```
Return: FractionalSolution { x, description, isValid, steps: [String] }
```

**Algorithm:**

1. Multiply both sides by `(x + d)` → `a·x + b = c·(x + d)`.
2. Expand → `a·x + b = c·x + c·d`.
3. Move terms → `(a − c)·x = c·d − b`.
4. Special case `a == c`:
   - If `c·d − b == 0` too → equation holds for all `x` *except* `x = −d`.
   - Else → contradiction, no solution.
5. Otherwise `x = (c·d − b) / (a − c)`.
6. **Extraneous-root check:** reject `x` if `x + d == 0`.
7. Substitute `x` back into the original equation for verification.

**Chart (FractionalViewModel):** Hyperbola `y = (a·x + b) / (x + d)` sampled in two pieces (left/right of `x = −d`), plus a horizontal line `y = c`. Asymptote marker at `(−d, 0)`. Solution marked green.

---

## 3. Free-Mode Numerical Solver

### 3.1 Expression Parser

**File:** [MathExpression.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/MathExpression.swift)

Implements a classic **Shunting-Yard** parser that converts an infix expression string into Reverse Polish Notation (RPN).

```swift
class MathExpression {
    init?(expression: String, variables: [String])
    func evaluate(values: [Double]) -> Double
    enum Token { case number(Double); case variable(Int); case op(Operator); case fn(Function) }
}
```

**Supported operators:** `+ − * / ^` (right-associative exponent) plus unary-minus auto-detection.

**Supported functions:** `sin`, `cos`, `tan`, `log` (base 10), `ln` (natural), `sqrt`, `exp`, `abs`. Plus `π` and `e` are accepted as constants (also available via the keyboard's function layout).

**Parsing contract:** variables are supplied positionally (`variables: ["x", "y"]`). The parser stores only a variable's integer index; the evaluator substitutes from `values: [Double]` by index. This keeps evaluation allocation-free.

### 3.2 Numerical Solver

**File:** [FreeModeSolver.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FreeModeSolver.swift)

```swift
class FreeModeSolver {
    static func solve(leftExpression: String,
                      rightExpression: String,
                      variables: [String]) -> FreeModeResult
}
```

**Strategy by variable count:**

- **1 variable** — Grid-scan `[−50, 50]` with 200 points. On sign-change → `bisection` (tolerance 10⁻¹⁰). If no sign-change found, start `newtonRaphson` from the best grid point (step h = 10⁻⁷).
- **2 variables** — `20 × 20` grid over `[−20, 20]²`. Take the point with smallest `|f|`; run `gradientDescent2D` with adaptive lr (×1.05 on success, ×0.5 on failure).
- **3 variables** — Fixed initial-guess set `[0, 1, −1, 0.5, −0.5, 2]ⁿ`; run `gradientDescentN` from each.

**Failure modes handled explicitly:** NaN/Infinity from `evaluate` (returns `nil`), derivative near zero in Newton step, learning-rate collapse in gradient descent.

---

## 4. Polynomial Factorization Engine

### 4.1 Data Model

**File:** [Polynomial.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/Polynomial.swift)

```swift
struct PolyItem: Equatable {
    let coefficient: Fraction
    let powers: [String: Int]         // variable -> exponent
    func totalDegree() -> Int
    func toString(sign: Bool) -> String
}

struct MultiVarPolynomial {
    var items: [PolyItem]
    var isZero: Bool
    var variables: [String]
    var mainVariable: String?         // the variable with highest total degree

    func gcdCoefficient() -> Int64
    func commonFactor() -> [String: Int]
    func factorizeWithSteps() -> ([String], [String])   // factors + derivation
}
```

### 4.2 Parser

**File:** [PolynomialParser.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/PolynomialParser.swift)

String → `MultiVarPolynomial`. The parser:

1. Strips whitespace.
2. Splits on `+` / `−` while preserving the leading sign on each term.
3. For each term, extracts an optional signed numeric coefficient (including fractions like `1/2`).
4. Parses the variable part: `x^2`, `ab`, `x^2y`, `a^(2)`, `b^(-3)` all work.

### 4.3 Factorization Strategy Chain

Called from [`factorizeWithSteps()`](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/Polynomial.swift#L76-L80):

1. **GCF extraction** — Factor out `gcdCoefficient()` and `commonFactor()` powers first.
2. **Two-term patterns** — Difference of squares `a² − b²` (works for constant `b²` too, e.g. `x^2 - 4`), difference of cubes `a³ − b³`, sum of cubes `a³ + b³`.
3. **Perfect-square recognition** — Matches `A² + 2AB + B²` against any ordered pair of squared terms plus a cross term.
4. **Single-variable quadratic** — For `ax² + bx + c`, runs the rational-root / discriminant path.
5. **Cross-multiplication** — Tries `(px + q)(rx + s)` form for bi-variate quadratics.
6. **Principal-variable method (主元法)** — Re-orders terms by powers of `mainVariable`, then recursively factorizes each coefficient polynomial. **Skipped** when the polynomial has only one variable.
7. **Grouping** — For 4+ terms, tries to partition into two pairs where each pair has a common factor and the remaining cofactors match.
8. **Substitution** — If a sub-expression `Y` appears in two or more places with different powers, substitutes `Y → t` and recursively factorizes in `t`.
9. **Term-adding** — Last-resort heuristic; adds `+k·x −k·x` for a few values of `k`, then tries grouping on the augmented expression.

Every successful step appends to the `steps` array, so the UI can explain *which strategy fired* and *what it produced*.

**Flowchart rendering:** [`FactorizationViewModel`](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FactorizationViewModel.swift) builds `flowNodes: [FlowNode]` by scanning `steps` for exact Chinese tags emitted by each strategy. Nodes whose tags appear are highlighted; otherwise they render gray. The list ends with a terminal "输出结果" node.

---

## 5. MVVM Layer

### 5.1 ViewModel Contract

Each of the five screens has exactly one ViewModel with this shape:

```swift
@MainActor
final class XxxViewModel: ObservableObject {
    @Published var inputText: String = ""          // or one per coefficient
    @Published var solution: XxxSolution? = nil    // defined in Model layer
    @Published var curvePoints: [ChartPoint] = []  // for chart-equipped screens
    @Published var markers: [MarkedPoint] = []     // optional highlighted points
    func solve() // calls pure model function, then populates @Published fields
}
```

Concrete implementations:

- [QuadraticViewModel.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/QuadraticViewModel.swift) — samples parabola around roots
- [LinearSystemViewModel.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/LinearSystemViewModel.swift) — samples two straight lines
- [FractionalViewModel.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FractionalViewModel.swift) — samples hyperbola in two halves
- [FreeModeViewModel.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FreeModeViewModel.swift) — delegates to FreeModeSolver
- [FactorizationViewModel.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FactorizationViewModel.swift) — factors + builds `flowNodes`

**Threading:** Every ViewModel is `@MainActor`, so all `@Published` writes happen on the main thread. Views use `@StateObject` to own their ViewModel for lifetime.

### 5.2 View Contract

Each View follows this pattern:

```swift
struct XxxView: View {
    @StateObject private var vm = XxxViewModel()
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                // 1. Input fields (bound to vm.$xxxText)
                // 2. Solve button (Haptic.success(); vm.solve())
                // 3. Result block — description + green "x = …"
                // 4. Chart — only if vm.curvePoints non-empty
                // 5. Steps — numbered list from vm.solution.steps
                // 6. Custom keyboard — SymbolKeyboard or PolyKeyboard (bottom)
            }
        }
        .navigationTitle("…")
    }
}
```

See the actual implementations in [QuadraticEquationView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/QuadraticEquationView.swift), [LinearSystemView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/LinearSystemView.swift), [FractionalEquationView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FractionalEquationView.swift), [FreeEquationView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FreeEquationView.swift), and [FactorizationView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FactorizationView.swift).

---

## 6. Custom Keyboards + Haptics

**File:** [KeyboardHelpers.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/KeyboardHelpers.swift) — shared types consumed by `FreeEquationView.swift` and `FactorizationView.swift`.

### 6.1 Haptic Feedback

watchOS 11 does not expose the SwiftUI sensory-feedback API, so the helper uses `WKInterfaceDevice.current().play(_:)` directly.

```swift
enum Haptic {
    static func tap()     // .click — normal keyboard key
    static func success() // .success — solve / factorize button
    static func warning() // .directionUp — delete / backspace
    static func error()   // .retry — clear / input validation failure
}
```

Every `KeyButton` calls `Haptic.tap()` on press. Solve buttons call `Haptic.success()`. The Delete button calls `Haptic.warning()`. Clear calls `Haptic.error()`.

### 6.2 KeyButton — color-coded keys

```swift
struct KeyButton: View {
    let label: String
    let role: KeyRole     // .number / .letter / .operator / .bracket / .function / .action / .variable
    let action: () -> Void
}
```

Color map:

| Role | Background | Text | Example |
|------|-----------|------|---------|
| `.number` | white opacity 0.15 | primary | `7`, `.` |
| `.letter` | teal opacity 0.25 | primary | `a`, `x` |
| `.operator` | blue opacity 0.35 | primary | `+`, `*`, `^` |
| `.bracket` | purple opacity 0.3 | primary | `(`, `)` |
| `.function` | orange opacity 0.3 | primary | `sin`, `√` |
| `.action` | red opacity 0.4 | white | Delete, Clear |
| `.variable` | indigo opacity 0.35 | primary | `x`, `y` (poly keyboard) |

### 6.3 SymbolKeyboard (free-mode) — 3 layouts

- **数字 (Digits):** 5×4 grid. `7 8 9 + (` / `4 5 6 - )` / `1 2 3 * ^` / `. 0 / = ,`
- **字母 (Letters):** 5×5 grid for `a-z`; last row has `z` + placeholder + Delete button.
- **函数 (Functions):** 3 rows. `sin cos tan √ (` / `ln log exp abs )` / `π e x y z`.

Each layout has a matching bottom row with the **Delete** (orange, haptic `.warning`) and **Clear** (red, haptic `.error`) buttons, except in letter mode where Delete is embedded inline.

### 6.4 PolyKeyboard (factorization)

- **数字:** 5×4 grid mixing digits, operators, `(`, `)`, plus variable shortcuts `x` and `y` on the bottom-right.
- **字母:** 5×5 grid `a-z`.

Same Delete/Clear bottom row. No function layout — polynomials do not support `sin`, `log`, etc.

### 6.5 ModeToggle

A pill-style toggle used to switch layouts. Active layout fills blue; others are gray.

---

## 7. Chart & Flowchart Components

### 7.1 PolylineChartView

**File:** [PolylineChartView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/PolylineChartView.swift)

Renders multiple line series on the same axes. Supports `MarkedPoint`s (colored circles + label) for roots, vertices, intersections.

**Auto-axes:** Takes the union of all charted points and markers, expands 5% on each side, always includes the origin if the natural range is reasonable. Draws x = 0 and y = 0 as dashed gray reference lines.

**Pixel math:**

```
pixel.x = 8 + (x − xMin) / (xMax − xMin) × (width − 16)
pixel.y = 8 + (1 − (y − yMin) / (yMax − yMin)) × (height − 16)
```

The `1 − …` on the y-axis inverts SwiftUI's top-down coordinate system so that higher values appear toward the top, matching mathematical convention.

### 7.2 FlowChartView

**File:** [FlowChartView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/FlowChartView.swift)

Vertical chain of `FlowNode`s:

1. A numbered circle on the left (gray = idle, blue = strategy fired on this input).
2. A rounded-rectangle label on the right showing the strategy name.
3. An `arrowtriangle.down.fill` SF Symbol connecting to the next node.

Used by the factorization screen to visualize the strategy chain.

---

## 8. watchOS Specific Constraints & Workarounds

| watchOS limitation | Workaround |
|--------------------|------------|
| `TextField.keyboardType(.decimalPad)` unavailable | Build `SymbolKeyboard` / `PolyKeyboard` as custom `VStack` of `.plain` buttons; manually insert/delete via `@Published` strings in the ViewModel |
| `.textFieldStyle(.roundedBorder)` unavailable | Use `.textFieldStyle(.plain)` + manual padding + gray `.background(Color.gray.opacity(0.2))` |
| `Darwin.sin` / `Darwin.abs` namespacing missing | Call `Foundation.sin(x)` / `Swift.abs(x)` explicitly |
| No system haptic `sensoryFeedback` modifier | `WKInterfaceDevice.current().play(.click)` / `.success` / `.directionUp` / `.retry` in `KeyboardHelpers.swift` |
| Small screen | Scroll everything in a `ScrollView`; use `.caption` / `.caption2` for secondary text; charts capped at `frame(height: 120)` |

---

## 9. Adding a New Solver (Checklist)

1. Add a new static method on `EquationSolver` — return a struct with `{ …, steps: [String] }`.
2. Create a `XxxViewModel.swift` (`@MainActor`, `@Published` input + solution + optional chart points).
3. Create a `XxxView.swift`; copy the pattern from `QuadraticEquationView.swift` but with the right number of input fields.
4. Add a `NavigationLink` in [ContentView.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/ContentView.swift).
5. If the solver uses floating-point output, pipe it through `Fraction.fromDouble(_:)` for the final display.
6. Build: `xcodebuild -scheme "GetAns Watch App" -destination '…' build`.
7. Add a line-item in this file's §2 and in `README.md`'s Five Modes table.

---

## 10. Common Pitfalls

- **Fraction overflow** — Avoid chaining more than ~4 multiplications with large `Int64` numerators. The polynomial engine guards this by checking `gcdCoefficient()` after every extraction step.
- **Extraneous roots in fractional equations** — Always run the `x + d == 0` check; the solver does, but if you bypass it, users will get division-by-zero *after* the fact.
- **Free-mode initialization sensitivity** — If 3-variable results look wrong, try adding more candidate starting points in `FreeModeSolver.solveMultiVariable`.
- **watchOS API surface** — Never add UIKit-style APIs; this is a pure `SwiftUI` watch target. `WKInterfaceObject`-style code will not build. Use only `WKInterfaceDevice` for haptics.
- **Flowchart false-positives** — `FactorizationViewModel.flowNodes` matches on exact Chinese strategy tags. When you add a new strategy to `Polynomial.swift`, add a corresponding keyword entry to the ViewModel's map or the new node will never highlight.
