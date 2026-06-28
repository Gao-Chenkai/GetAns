# AGENTS — Development Workflows

This file describes the **conventions, workflows, and decision rules** for AI agents and human developers working on GetAns. It answers:

- Which files to read first when picking up a task.
- Which changesets to batch into a single edit vs. separate edits.
- How to verify changes before considering a task complete.
- What kind of output (code, docs, tests) is expected for each class of change.

---

## 1. Default Dev Loop

For any issue or feature request, follow this order:

1. **Read** the relevant file first (never edit blindly). Top-of-mind entry points:
   - Solver bugs → [EquationSolver.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/EquationSolver.swift)
   - Expression parser issues → [MathExpression.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/MathExpression.swift)
   - Polynomial factorization → [Polynomial.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/Polynomial.swift) + [PolynomialParser.swift](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/PolynomialParser.swift)
   - UI bugs → the corresponding `XxxView.swift`
2. **Edit** the minimal file set (see §2 below).
3. **Build** with `xcodebuild` (§3) and verify no warnings/errors.
4. **Run** on the simulator or a paired Apple Watch; walk through each mode.
5. **Report** a summary — link to changed files by line range.

**Do NOT pro-actively create new documentation files.** Only edit existing ones, and only create files when explicitly instructed.

---

## 2. Batching Strategy

| Class of change | How to batch |
|-----------------|--------------|
| Pure algorithm change inside a single solver (e.g., fix Δ formula in quadratic) | One `Edit` on the solver file. Add a matching `steps` entry. Verify downstream View still compiles. |
| Algorithm change that touches a `Solution` struct shape (e.g., adding `steps`) | Two `Edit` calls in one turn: first the solver struct, then each View that reads it. Then build. |
| UI-only change (new button, restyled text, extra keyboard key) | Edit only the `XxxView.swift` file. Do not touch solvers. |
| New feature (e.g., new equation mode) | At minimum: one `EquationSolver` method + one `XxxView.swift` + one `ContentView.swift` `NavigationLink`. Batch all three in one turn; build after. |
| Cross-cutting refactor (e.g., rename `Solution` → `Result` everywhere) | Use a `grep` + multi-file `Edit` loop. Run the build **before** declaring done. |

**Antipattern:** Making solver changes without also checking that Views consuming the old struct still compile. The solver–View boundary is the most common source of silent breakage.

---

## 3. Verification / Build Commands

**Primary build** (always run before declaring a task done):

```bash
cd /Users/chenkaigao/Documents/Program/Swift/GetAns
xcodebuild -scheme "GetAns Watch App" \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)' build
```

**Expected:** `BUILD SUCCEEDED` with zero errors. Warnings are acceptable only if pre-existing.

**Sanity manual checks** (for solver changes):

1. Open the affected mode on a simulator.
2. Type the canonical example from `CODE_WIKI.md` §2 (e.g., `1, −5, 6` for quadratic).
3. Confirm the roots match and every step line parses as non-empty English text.

---

## 4. Coding Conventions

### 4.1 Naming

- Solver structs: `<Domain>Solution` (e.g., `QuadraticSolution`, `LinearSystemSolution`, `FractionalSolution`).
- View files: `<Domain>View.swift`, matching the struct name.
- Internal helpers: camelCase; math symbols use Unicode (e.g., `Δ` in comments, but variable names use English: `delta` or `discriminant`).

### 4.2 Step Text

- Every step string must be a **complete English sentence** (starts capitalized, ends with a period or `=`, no trailing whitespace).
- Use Unicode math glyphs where it improves readability: `Δ`, `²`, `³`, `₁`, `₂`, `±`, `√`, `≠`, `≈`.
- Format numeric results to 4 decimals via `String(format: "%.4f", …)` or equivalent.
- Always include a verification / substitution step at the end for solvers that return real numbers.

### 4.3 watchOS Hard Blocklist

Never use any of these in new code — they either do not exist or silently degrade on watchOS:

- `.keyboardType(...)` on `TextField`.
- `.textFieldStyle(.roundedBorder)` — use `.plain` + manual background.
- `Darwin.sin`, `Darwin.abs`, `Darwin.sqrt` — use `Foundation.sin(x)` / `Swift.abs(x)` / `Foundation.sqrt(x)`.
- `UIView`, `UIViewController`, `WKInterfaceObject` families — pure SwiftUI only.
- `UITableView`, `UICollectionView`, `UIPickerView` — use `List`, `ForEach`, `Picker(selection:)` with `.wheel` style.

### 4.4 Code Style

- 4-space indent (no tabs).
- Max 120 columns.
- One blank line between top-level declarations.
- No inline `/* … */` comments inside function bodies; prefer line comments `//` where genuinely needed. **Do not add comments just for the sake of them.**

---

## 5. Agent: How to Approach Common Task Types

### 5.1 "Add step-by-step output"

1. Read the solver method.
2. Add `var steps: [String] = []` at the top.
3. Before each meaningful branch (Δ computation, Cramer's D/Dx/Dy, denominator checks), append an explanatory step.
4. After computing the final value, append a verification step.
5. Return `XxxSolution(..., steps: steps)` instead of the previous value-return.
6. Open the corresponding View. Wrap the existing result block in an `if !sol.steps.isEmpty { … ForEach(0..<sol.steps.count) { "\(i+1). \(step)" } }`.
7. Build.

### 5.2 "Fix a solver bug"

1. Confirm the bug with a concrete numeric example (record it in your reply).
2. Edit the solver method. Keep the existing `steps` structure — only modify the math.
3. Re-run the same example manually against the new code in your head; confirm the fix.
4. Build; check the View displays.

### 5.3 "Add a new factorization strategy"

1. Read [`factorizeWithSteps()`](file:///Users/chenkaigao/Documents/Program/Swift/GetAns/GetAns%20Watch%20App/Polynomial.swift#L76-L80) to understand the existing chain.
2. Insert your new strategy at the right priority point. Return `(factors, steps)` early on success; otherwise fall through to the next strategy.
3. Always append at least one `steps` entry describing: what you tried, why you tried it, and what it produced.
4. Build + manual check with a polynomial that exercises your new code path.

### 5.4 "Add a new free-mode function / operator"

1. Extend `MathExpression.Token.Function` enum.
2. Add a `func evaluate(_: Double) -> Double` case.
3. Update `ExpressionParser.tokenize` if the function name contains non-letter characters (otherwise the default functions-set lookup handles it).
4. Test with a concrete left/right expression pair.

### 5.5 "Refactor `Fraction` arithmetic"

- **Before** touching operators, write down three known-answer test cases (e.g., `1/2 + 1/3 = 5/6`, `−3/4 * 8/9 = −2/3`, `1/0` guard).
- After editing, verify those three pass by mental math or temporary debug prints.
- Never widen beyond `Int64` without a perf/memory argument.

---

## 6. Document Lifecycle

These three documents are **kept in sync with code**:

- `README.md` — update only when the user-facing feature set or project layout changes.
- `CODE_WIKI.md` — update when adding a new solver, a new parser step, or a watchOS workaround.
- `AGENTS.md` (this file) — update when the dev loop itself changes (new conventions, new tooling, new target platform).

Do **not** version these in release notes; they are living references.

---

## 7. Expected Output by Task Type

| Task | Files to change | Verification |
|------|-----------------|--------------|
| Solver fix | 1 solver file + 0-1 Views | `xcodebuild` + manual example |
| New solver | 1 solver method + 1 View + 1 line in `ContentView` | `xcodebuild` + 2 manual examples |
| UI tweak | 1 View file | Visual inspection on simulator |
| Parser bug | `PolynomialParser.swift` or `MathExpression.swift` | `xcodebuild` + concrete input string |
| Factorization strategy | `Polynomial.swift` | `xcodebuild` + a polynomial that triggers the new path |

---

## 8. Anti-patterns

- **Prolific file creation** — one `README.md` already documents the project. Don't spawn `QUICKSTART.md`, `ARCHITECTURE.md`, etc., unless specifically asked.
- **Comment bloat** — Don't restate what the code clearly says. Comments are for non-obvious invariants (e.g. "watchOS: this call intentionally avoids `Darwin.*`").
- **Cross-file speculative refactors** — Don't rename structs across 4 files just because a name could be "better." Rename only when existing names cause a real bug or API confusion.
- **Skipping the build step** — If a task touched anything in `GetAns Watch App/`, run `xcodebuild` before finishing. A missed `steps` field on a `Solution` struct crashes the View layer.
