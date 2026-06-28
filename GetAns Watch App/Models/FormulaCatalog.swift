import Foundation

// MARK: - Formula catalog
// Curated, hand-written cheat-sheet. Each Formula can optionally carry a
// `calculator` (declared at the bottom of the file) so the detail screen
// offers a "试算" entry point. Formulas that are identities or too abstract
// (e.g. 三角恒等式, 乘积法则) are intentionally left without one.
enum FormulaCatalog {
    static let all: [Formula] = [
        // 代数 -----------------------------------------------------------------
        Formula(category: .algebra, name: "一元二次求根公式",
                expression: "x = (-b ± √Δ) / 2a",
                description: "Δ = b² - 4ac,Δ>0 两根,Δ=0 一根,Δ<0 无实根。",
                example: "x² - 5x + 6 = 0 → x = 2 或 x = 3",
                calculator: .quadraticRoots),
        Formula(category: .algebra, name: "完全平方公式",
                expression: "(a ± b)² = a² ± 2ab + b²",
                description: "用于配方或识别完全平方式。",
                example: nil),
        Formula(category: .algebra, name: "平方差公式",
                expression: "a² - b² = (a+b)(a-b)",
                description: "因式分解常用工具。",
                example: "x² - 4 = (x+2)(x-2)",
                calculator: .differenceOfSquares),
        Formula(category: .algebra, name: "立方和 / 立方差",
                expression: "a³ ± b³ = (a ± b)(a² ∓ ab + b²)",
                description: "高次因式分解的常用手段。",
                example: nil),
        Formula(category: .algebra, name: "韦达定理",
                expression: "x₁ + x₂ = -b/a, x₁·x₂ = c/a",
                description: "已知根求系数,或反之。",
                example: nil,
                calculator: .vieta),
        Formula(category: .algebra, name: "对数换底",
                expression: "logₐb = logₖb / logₖa",
                description: "把任意底的对数换为常用底。",
                example: nil,
                calculator: .logBaseChange),

        // 几何 -----------------------------------------------------------------
        Formula(category: .geometry, name: "圆的面积 / 周长",
                expression: "S = πr², C = 2πr",
                description: "r 为半径。",
                example: nil,
                calculator: .circle),
        Formula(category: .geometry, name: "扇形面积",
                expression: "S = ½r²θ",
                description: "θ 用弧度制。",
                example: nil,
                calculator: .sectorArea),
        Formula(category: .geometry, name: "三角形面积 (海伦公式)",
                expression: "S = √(s(s-a)(s-b)(s-c))",
                description: "s = (a+b+c)/2,三边长。",
                example: nil,
                calculator: .heron),
        Formula(category: .geometry, name: "勾股定理",
                expression: "a² + b² = c²",
                description: "直角三角形斜边长。",
                example: "3, 4, 5",
                calculator: .pythagoras),
        Formula(category: .geometry, name: "点到直线距离",
                expression: "d = |Ax₀ + By₀ + C| / √(A²+B²)",
                description: "直线 Ax+By+C=0 到点 (x₀,y₀) 的距离。",
                example: nil,
                calculator: .pointToLine),

        // 三角 -----------------------------------------------------------------
        Formula(category: .trigonometry, name: "基本恒等式",
                expression: "sin²x + cos²x = 1",
                description: "三角函数的核心恒等式。",
                example: nil),
        Formula(category: .trigonometry, name: "两角和差",
                expression: "sin(A±B) = sinAcosB ± cosAsinB",
                description: "cos 和 tan 形式类似。",
                example: nil),
        Formula(category: .trigonometry, name: "二倍角",
                expression: "sin2x = 2sinx·cosx",
                description: "cos2x = 1 - 2sin²x = 2cos²x - 1。",
                example: nil,
                calculator: .doubleAngle),
        Formula(category: .trigonometry, name: "和差化积",
                expression: "sinA + sinB = 2 sin((A+B)/2) cos((A-B)/2)",
                description: "常用于化简三角方程。",
                example: nil),
        Formula(category: .trigonometry, name: "正弦定理",
                expression: "a / sinA = b / sinB = c / sinC = 2R",
                description: "R 为外接圆半径。",
                example: nil),
        Formula(category: .trigonometry, name: "余弦定理",
                expression: "c² = a² + b² - 2ab·cosC",
                description: "已知三边或两边夹角求第三边。",
                example: nil,
                calculator: .lawOfCosines),

        // 微积分 ---------------------------------------------------------------
        Formula(category: .calculus, name: "幂函数求导",
                expression: "(xⁿ)' = n·xⁿ⁻¹",
                description: "n 为任意实数。",
                example: nil,
                calculator: .powerDerivative),
        Formula(category: .calculus, name: "常用求导",
                expression: "(sinx)' = cosx, (eˣ)' = eˣ",
                description: "(cosx)' = -sinx, (lnx)' = 1/x。",
                example: nil),
        Formula(category: .calculus, name: "乘积法则",
                expression: "(uv)' = u'v + uv'",
                description: "两个函数相乘求导。",
                example: nil),
        Formula(category: .calculus, name: "链式法则",
                expression: "(f(g(x)))' = f'(g(x))·g'(x)",
                description: "复合函数求导。",
                example: nil),
        Formula(category: .calculus, name: "幂函数积分",
                expression: "∫ xⁿ dx = xⁿ⁺¹ / (n+1) + C  (n≠-1)",
                description: "基本积分公式。",
                example: nil,
                calculator: .powerIntegral),

        // 数列 -----------------------------------------------------------------
        Formula(category: .sequence, name: "等差数列通项",
                expression: "aₙ = a₁ + (n-1)d",
                description: "d 为公差。",
                example: nil,
                calculator: .arithmeticTerm),
        Formula(category: .sequence, name: "等差数列求和",
                expression: "Sₙ = n(a₁ + aₙ) / 2",
                description: "前 n 项和。",
                example: nil,
                calculator: .arithmeticSum),
        Formula(category: .sequence, name: "等比数列通项",
                expression: "aₙ = a₁ · qⁿ⁻¹",
                description: "q 为公比,|q|≠1。",
                example: nil,
                calculator: .geometricTerm),
        Formula(category: .sequence, name: "等比数列求和",
                expression: "Sₙ = a₁(1 - qⁿ) / (1 - q)",
                description: "|q|<1 时极限 S = a₁/(1-q)。",
                example: nil,
                calculator: .geometricSum),

        // 概率 -----------------------------------------------------------------
        Formula(category: .probability, name: "古典概型",
                expression: "P(A) = m / n",
                description: "m 为有利结果数,n 为总结果数。",
                example: nil,
                calculator: .classicalProbability),
        Formula(category: .probability, name: "条件概率",
                expression: "P(A|B) = P(A∩B) / P(B)",
                description: "在 B 发生的条件下 A 发生的概率。",
                example: nil,
                calculator: .conditionalProbability),
        Formula(category: .probability, name: "贝叶斯公式",
                expression: "P(A|B) = P(B|A)·P(A) / P(B)",
                description: "由结果反推原因。",
                example: nil,
                calculator: .bayes),
        Formula(category: .probability, name: "期望与方差",
                expression: "E(X) = Σxᵢpᵢ, D(X) = E(X²) - E(X)²",
                description: "离散随机变量。",
                example: nil)
    ]

    static func grouped() -> [(Formula.Category, [Formula])] {
        Formula.Category.allCases.map { cat in
            (cat, all.filter { $0.category == cat })
        }
    }
}

// MARK: - Calculator catalog
// Each `FormulaCalculator` is built from a small set of helpers (input/output
// fields + compute closure). The compute closures never throw — invalid input
// returns `nil` so the View can show an error state.
private extension FormulaCalculator {
    // MARK: algebra
    static let quadraticRoots: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a", label: "a", placeholder: "二次项系数"),
                .init(id: "b", label: "b", placeholder: "一次项系数"),
                .init(id: "c", label: "c", placeholder: "常数项")
            ],
            outputs: [
                .init(id: "x1", label: "x₁", placeholder: ""),
                .init(id: "x2", label: "x₂", placeholder: "")
            ],
            compute: { i in
                guard let a = i["a"], let b = i["b"], let c = i["c"], a != 0 else { return nil }
                let d = b * b - 4 * a * c
                guard d >= 0 else { return nil }
                let s = Foundation.sqrt(d)
                return [
                    "x1": (-b + s) / (2 * a),
                    "x2": (-b - s) / (2 * a)
                ]
            }
        )
    }()

    static let differenceOfSquares: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a", label: "a", placeholder: "底数 a"),
                .init(id: "b", label: "b", placeholder: "底数 b")
            ],
            outputs: [
                .init(id: "diff", label: "a² - b²", placeholder: ""),
                .init(id: "factored", label: "(a+b)(a-b)", placeholder: "")
            ],
            compute: { i in
                guard let a = i["a"], let b = i["b"] else { return nil }
                return ["diff": a * a - b * b, "factored": (a + b) * (a - b)]
            }
        )
    }()

    static let vieta: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a", label: "a", placeholder: "二次项系数"),
                .init(id: "b", label: "b", placeholder: "一次项系数"),
                .init(id: "c", label: "c", placeholder: "常数项")
            ],
            outputs: [
                .init(id: "sum", label: "x₁ + x₂", placeholder: ""),
                .init(id: "prod", label: "x₁ · x₂", placeholder: "")
            ],
            compute: { i in
                guard let a = i["a"], let b = i["b"], let c = i["c"], a != 0 else { return nil }
                return ["sum": -b / a, "prod": c / a]
            }
        )
    }()

    static let logBaseChange: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a", label: "底 a", placeholder: "对数底 a>0, a≠1"),
                .init(id: "b", label: "真数 b", placeholder: "b>0"),
                .init(id: "k", label: "新底 k", placeholder: "k>0, k≠1")
            ],
            outputs: [
                .init(id: "result", label: "logₐb", placeholder: "")
            ],
            compute: { i in
                guard let a = i["a"], let b = i["b"], let k = i["k"],
                      a > 0, b > 0, k > 0, a != 1, k != 1 else { return nil }
                return ["result": Foundation.log(b) / Foundation.log(a)]
            }
        )
    }()

    // MARK: geometry
    static let circle: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "r", label: "r", placeholder: "半径")
            ],
            outputs: [
                .init(id: "area", label: "面积 S", placeholder: ""),
                .init(id: "perim", label: "周长 C", placeholder: "")
            ],
            compute: { i in
                guard let r = i["r"], r >= 0 else { return nil }
                return ["area": .pi * r * r, "perim": 2 * .pi * r]
            }
        )
    }()

    static let sectorArea: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "r", label: "r", placeholder: "半径"),
                .init(id: "theta", label: "θ", placeholder: "圆心角(弧度)")
            ],
            outputs: [
                .init(id: "area", label: "面积 S", placeholder: "")
            ],
            compute: { i in
                guard let r = i["r"], let t = i["theta"], r >= 0 else { return nil }
                return ["area": 0.5 * r * r * t]
            }
        )
    }()

    static let heron: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a", label: "a", placeholder: "边长 a"),
                .init(id: "b", label: "b", placeholder: "边长 b"),
                .init(id: "c", label: "c", placeholder: "边长 c")
            ],
            outputs: [
                .init(id: "area", label: "面积 S", placeholder: "")
            ],
            compute: { i in
                guard let a = i["a"], let b = i["b"], let c = i["c"],
                      a > 0, b > 0, c > 0,
                      a + b > c, a + c > b, b + c > a else { return nil }
                let s = (a + b + c) / 2
                let v = s * (s - a) * (s - b) * (s - c)
                guard v >= 0 else { return nil }
                return ["area": Foundation.sqrt(v)]
            }
        )
    }()

    static let pythagoras: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a", label: "a", placeholder: "直角边 a"),
                .init(id: "b", label: "b", placeholder: "直角边 b")
            ],
            outputs: [
                .init(id: "c", label: "斜边 c", placeholder: "")
            ],
            compute: { i in
                guard let a = i["a"], let b = i["b"], a >= 0, b >= 0 else { return nil }
                return ["c": Foundation.sqrt(a * a + b * b)]
            }
        )
    }()

    static let pointToLine: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "A", label: "A", placeholder: "直线 x 系数"),
                .init(id: "B", label: "B", placeholder: "直线 y 系数"),
                .init(id: "C", label: "C", placeholder: "直线常数"),
                .init(id: "x0", label: "x₀", placeholder: "点 x 坐标"),
                .init(id: "y0", label: "y₀", placeholder: "点 y 坐标")
            ],
            outputs: [
                .init(id: "d", label: "距离 d", placeholder: "")
            ],
            compute: { i in
                guard let A = i["A"], let B = i["B"], let C = i["C"],
                      let x0 = i["x0"], let y0 = i["y0"] else { return nil }
                let denom = Foundation.sqrt(A * A + B * B)
                guard denom > 1e-12 else { return nil }
                return ["d": abs(A * x0 + B * y0 + C) / denom]
            }
        )
    }()

    // MARK: trigonometry
    static let doubleAngle: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "x", label: "x", placeholder: "角度(弧度)")
            ],
            outputs: [
                .init(id: "sin2x", label: "sin2x", placeholder: ""),
                .init(id: "cos2x", label: "cos2x", placeholder: "")
            ],
            compute: { i in
                guard let x = i["x"] else { return nil }
                let s = Foundation.sin(x), c = Foundation.cos(x)
                return ["sin2x": 2 * s * c, "cos2x": 1 - 2 * s * s]
            }
        )
    }()

    static let lawOfCosines: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a", label: "a", placeholder: "边 a"),
                .init(id: "b", label: "b", placeholder: "边 b"),
                .init(id: "C", label: "C", placeholder: "夹角(弧度)")
            ],
            outputs: [
                .init(id: "c", label: "对边 c", placeholder: "")
            ],
            compute: { i in
                guard let a = i["a"], let b = i["b"], let C = i["C"] else { return nil }
                let v = a * a + b * b - 2 * a * b * Foundation.cos(C)
                guard v >= 0 else { return nil }
                return ["c": Foundation.sqrt(v)]
            }
        )
    }()

    // MARK: calculus
    static let powerDerivative: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "x", label: "x", placeholder: "自变量"),
                .init(id: "n", label: "n", placeholder: "指数")
            ],
            outputs: [
                .init(id: "result", label: "(xⁿ)'", placeholder: "")
            ],
            compute: { i in
                guard let x = i["x"], let n = i["n"] else { return nil }
                return ["result": n * Foundation.pow(x, n - 1)]
            }
        )
    }()

    static let powerIntegral: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "x", label: "x", placeholder: "积分上限"),
                .init(id: "n", label: "n", placeholder: "指数 (n≠-1)")
            ],
            outputs: [
                .init(id: "result", label: "∫₀ˣ tⁿ dt", placeholder: "")
            ],
            compute: { i in
                guard let x = i["x"], let n = i["n"], n != -1 else { return nil }
                return ["result": Foundation.pow(x, n + 1) / (n + 1)]
            }
        )
    }()

    // MARK: sequence
    static let arithmeticTerm: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a1", label: "a₁", placeholder: "首项"),
                .init(id: "d", label: "d", placeholder: "公差"),
                .init(id: "n", label: "n", placeholder: "项数")
            ],
            outputs: [
                .init(id: "an", label: "aₙ", placeholder: "")
            ],
            compute: { i in
                guard let a1 = i["a1"], let d = i["d"], let n = i["n"], n >= 1 else { return nil }
                return ["an": a1 + (n - 1) * d]
            }
        )
    }()

    static let arithmeticSum: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a1", label: "a₁", placeholder: "首项"),
                .init(id: "d", label: "d", placeholder: "公差"),
                .init(id: "n", label: "n", placeholder: "项数")
            ],
            outputs: [
                .init(id: "sum", label: "Sₙ", placeholder: "")
            ],
            compute: { i in
                guard let a1 = i["a1"], let d = i["d"], let n = i["n"], n >= 1 else { return nil }
                let an = a1 + (n - 1) * d
                return ["sum": n * (a1 + an) / 2]
            }
        )
    }()

    static let geometricTerm: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a1", label: "a₁", placeholder: "首项"),
                .init(id: "q", label: "q", placeholder: "公比"),
                .init(id: "n", label: "n", placeholder: "项数")
            ],
            outputs: [
                .init(id: "an", label: "aₙ", placeholder: "")
            ],
            compute: { i in
                guard let a1 = i["a1"], let q = i["q"], let n = i["n"], n >= 1 else { return nil }
                return ["an": a1 * Foundation.pow(q, n - 1)]
            }
        )
    }()

    static let geometricSum: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "a1", label: "a₁", placeholder: "首项"),
                .init(id: "q", label: "q", placeholder: "公比 (q≠1)"),
                .init(id: "n", label: "n", placeholder: "项数")
            ],
            outputs: [
                .init(id: "sum", label: "Sₙ", placeholder: "")
            ],
            compute: { i in
                guard let a1 = i["a1"], let q = i["q"], let n = i["n"], n >= 1, q != 1 else { return nil }
                return ["sum": a1 * (1 - Foundation.pow(q, n)) / (1 - q)]
            }
        )
    }()

    // MARK: probability
    static let classicalProbability: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "m", label: "m", placeholder: "有利结果数"),
                .init(id: "n", label: "n", placeholder: "总结果数")
            ],
            outputs: [
                .init(id: "p", label: "P(A)", placeholder: "")
            ],
            compute: { i in
                guard let m = i["m"], let n = i["n"], n > 0, m >= 0, m <= n else { return nil }
                return ["p": m / n]
            }
        )
    }()

    static let conditionalProbability: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "AB", label: "P(A∩B)", placeholder: "A 与 B 同时"),
                .init(id: "B", label: "P(B)", placeholder: "B 发生概率")
            ],
            outputs: [
                .init(id: "result", label: "P(A|B)", placeholder: "")
            ],
            compute: { i in
                guard let ab = i["AB"], let b = i["B"], b > 0 else { return nil }
                return ["result": ab / b]
            }
        )
    }()

    static let bayes: FormulaCalculator = {
        FormulaCalculator(
            inputs: [
                .init(id: "BA", label: "P(B|A)", placeholder: ""),
                .init(id: "A", label: "P(A)", placeholder: ""),
                .init(id: "B", label: "P(B)", placeholder: "P(B)>0")
            ],
            outputs: [
                .init(id: "result", label: "P(A|B)", placeholder: "")
            ],
            compute: { i in
                guard let ba = i["BA"], let a = i["A"], let b = i["B"], b > 0 else { return nil }
                return ["result": ba * a / b]
            }
        )
    }()
}
