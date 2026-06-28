import Foundation

struct PolyItem: Equatable {
    let coefficient: Fraction
    let powers: [String: Int]
    
    func power(of variable: String) -> Int { return powers[variable] ?? 0 }
    func totalDegree() -> Int { return powers.values.reduce(0, +) }
    
    func toString(sign: Bool = true) -> String {
        var result = ""
        if sign { result += coefficient.numerator < 0 ? "-" : "+" }
        else if coefficient.numerator < 0 { result += "-" }
        let absNum = abs(coefficient.numerator)
        let needsCoeff = absNum != 1 || powers.isEmpty || coefficient.denominator != 1
        if needsCoeff {
            if coefficient.denominator == 1 { result += "\(absNum)" }
            else { result += coefficient.display }
        }
        for (v, p) in powers.sorted(by: { $0.key < $1.key }) {
            if p == 1 { result += v }
            else { result += "\(v)^\(p)" }
        }
        return result
    }
}

struct MultiVarPolynomial {
    var items: [PolyItem]
    
    var isZero: Bool { return items.isEmpty || items.allSatisfy { $0.coefficient.numerator == 0 } }
    var variables: [String] {
        var vars: Set<String> = []
        for item in items { for v in item.powers.keys { vars.insert(v) } }
        return Array(vars).sorted()
    }
    var mainVariable: String? {
        var totals: [String: Int] = [:]
        for item in items { for (v, p) in item.powers { totals[v, default: 0] += p } }
        return totals.max(by: { $0.value < $1.value })?.key
    }
    
    func gcdCoefficient() -> Int64 {
        let coeffs = items.map { abs($0.coefficient.numerator) }.filter { $0 > 0 }
        if coeffs.isEmpty { return 1 }
        var g = coeffs[0]
        for c in coeffs { g = Self.gcdInt(g, c) }
        return g
    }
    
    func commonFactor() -> [String: Int] {
        guard let first = items.first else { return [:] }
        var common = first.powers
        for item in items.dropFirst() {
            var newCommon: [String: Int] = [:]
            for (v, p) in common { if let ip = item.powers[v], ip >= p { newCommon[v] = p } }
            common = newCommon
        }
        return common
    }
    
    func toString() -> String {
        if items.isEmpty { return "0" }
        var result = ""
        for (i, item) in items.enumerated() {
            result += i == 0 ? item.toString(sign: false) : item.toString(sign: true)
        }
        return result
    }
    
    func factorize() -> [String] {
        let (factors, _) = factorizeWithSteps()
        return factors
    }
    
    func factorizeWithSteps() -> ([String], [String]) {
        if isZero { return (["0"], ["原式为 0"]) }
        if items.count == 1 { return ([items[0].toString(sign: false)], ["原式 = \(items[0].toString(sign: false)) (已最简)"]) }
        
        var poly = self
        var factors: [String] = []
        var steps: [String] = []
        steps.append("原式 = \(toString())")
        
        // 1. 提取公因式法
        let g = poly.gcdCoefficient()
        if g > 1 {
            factors.append("\(g)")
            poly = poly.divideByCoefficient(g)
            steps.append("【提取公因数】提取系数最大公约数 \(g)")
            steps.append("= \(g) × (\(poly.toString()))")
        }
        let cf = poly.commonFactor()
        if !cf.isEmpty {
            let cfStr = formatFactor(cf)
            factors.append(cfStr)
            poly = poly.divideByFactor(cf)
            steps.append("【提取公因式】提取变量公因式 \(cfStr)")
            steps.append("= \(cfStr) × (\(poly.toString()))")
        }
        if poly.isZero || poly.items.count == 1 {
            if !poly.isZero { factors.append(poly.items[0].toString(sign: false)) }
            if factors.isEmpty { return ([toString()], ["原式已是最简"]) }
            let final = factors.joined(separator: "×")
            steps.append("最终结果: = \(final)")
            return (factors, steps)
        }
        
        // 2. 公式法 - 完全平方
        if let (result, detailSteps) = poly.checkPerfectSquareWithSteps() {
            factors.append(result)
            steps.append("【公式法：完全平方】")
            steps.append(contentsOf: detailSteps)
            steps.append("= \(factors.joined(separator: "×"))")
            return (factors, steps)
        }
        // 平方差
        if let (result, detailSteps) = poly.checkDifferenceOfSquaresWithSteps() {
            factors.append(result)
            steps.append("【公式法：平方差】")
            steps.append(contentsOf: detailSteps)
            steps.append("= \(factors.joined(separator: "×"))")
            return (factors, steps)
        }
        // 立方
        if let (result, detailSteps) = poly.checkCubeFormulaWithSteps() {
            factors.append(result)
            steps.append("【公式法：立方和/差】")
            steps.append(contentsOf: detailSteps)
            steps.append("= \(factors.joined(separator: "×"))")
            return (factors, steps)
        }
        
        // 3. 十字相乘法
        if let (result, detailSteps) = poly.crossMultiplyWithSteps() {
            factors.append(contentsOf: result)
            steps.append("【十字相乘法】")
            steps.append(contentsOf: detailSteps)
            steps.append("= \(factors.joined(separator: "×"))")
            return (factors, steps)
        }
        
        // 4. 主元法（仅在多变量时使用；单变量多项式已由前序方法处理）
        if poly.variables.count >= 2, let v = poly.mainVariable {
            let (result, detailSteps) = poly.principalVariableMethodWithSteps(v)
            factors.append(contentsOf: result)
            steps.append("【主元法】以 \(v) 为主元")
            steps.append(contentsOf: detailSteps)
            steps.append("= \(factors.joined(separator: "×"))")
            return (factors, steps)
        }
        
        // 5. 分组分解法
        if let (result, detailSteps) = poly.groupDecomposeWithSteps() {
            factors.append(contentsOf: result)
            steps.append("【分组分解法】")
            steps.append(contentsOf: detailSteps)
            steps.append("= \(factors.joined(separator: "×"))")
            return (factors, steps)
        }
        
        // 6. 暴力枚举
        if let (result, detailSteps) = poly.bruteForceFactorizeWithSteps() {
            factors.append(contentsOf: result)
            steps.append("【枚举法】")
            steps.append(contentsOf: detailSteps)
            steps.append("= \(factors.joined(separator: "×"))")
            return (factors, steps)
        }
        
        factors.append("(\(poly.toString()))")
        steps.append("不可再分解")
        steps.append("= \(factors.joined(separator: "×"))")
        return (factors, steps)
    }
    
    // 完全平方带步骤
    private func checkPerfectSquareWithSteps() -> (String, [String])? {
        if items.count != 3 { return nil }
        var singleVarQuads: [PolyItem] = []
        var mixedItems: [PolyItem] = []
        for item in items {
            if item.totalDegree() == 2 && item.powers.count == 1 {
                if let (_, p) = item.powers.first, p == 2 { singleVarQuads.append(item) }
            } else if item.totalDegree() == 2 && item.powers.count == 2 {
                if item.powers.values.allSatisfy({ $0 == 1 }) { mixedItems.append(item) }
            }
        }
        if singleVarQuads.count != 2 || mixedItems.count != 1 { return nil }
        let v1 = singleVarQuads[0].powers.first!.key
        let v2 = singleVarQuads[1].powers.first!.key
        if v1 == v2 { return nil }
        let mi = mixedItems[0]
        if mi.powers[v1] != 1 || mi.powers[v2] != 1 { return nil }
        let a1 = singleVarQuads[0].coefficient
        let a2 = singleVarQuads[1].coefficient
        let ab = mi.coefficient
        guard let sqrtA1 = sqrtFraction(a1), let sqrtA2 = sqrtFraction(a2) else { return nil }
        
        let two = Fraction(numerator: 2, denominator: 1)
        let expectedPos = two * sqrtA1 * sqrtA2
        let term1 = formatTerm(sqrtA1, v1)
        let term2 = formatTerm(sqrtA2, v2)
        
        var detailSteps: [String] = []
        detailSteps.append("公式: (A±B)² = A² ± 2AB + B²")
        detailSteps.append("A² = \(a1.display)\(v1)² → A = \(sqrtA1.display)\(v1)")
        detailSteps.append("B² = \(a2.display)\(v2)² → B = \(sqrtA2.display)\(v2)")
        detailSteps.append("计算 2AB = 2 × \(sqrtA1.display)\(v1) × \(sqrtA2.display)\(v2) = \(expectedPos.display)\(v1)\(v2)")
        detailSteps.append("原式中交叉项 = \(ab.display)\(v1)\(v2)")
        var result: String? = nil
        if ab == expectedPos {
            detailSteps.append("符号为正 → (A+B)²")
            result = "(\(term1)+\(term2))^2"
        } else if ab == -expectedPos {
            detailSteps.append("符号为负 → (A-B)²")
            result = "(\(term1)-\(term2))^2"
        }
        guard let r = result else { return nil }
        detailSteps.append("结果: = \(r)")
        return (r, detailSteps)
    }
    
    private func checkDifferenceOfSquaresWithSteps() -> (String, [String])? {
        if items.count != 2 { return nil }
        let i1 = items[0], i2 = items[1]
        // 两系数必须异号（A² - B²）
        if i1.coefficient.numerator * i2.coefficient.numerator >= 0 { return nil }

        // 每一项都必须是完全平方：
        //   - 有变量时必须是变量²形式（每个变量次数都是 2）
        //   - 无变量时系数的绝对值必须是完全平方数
        func checkSquareItem(_ it: PolyItem) -> (String, Fraction)? {
            // 检查系数的绝对值是否完全平方
            let absCoeff = Fraction(numerator: abs(it.coefficient.numerator), denominator: it.coefficient.denominator)
            guard let sqrtC = sqrtFraction(absCoeff) else { return nil }
            if it.powers.isEmpty {
                // 纯常数项，作为 B 的数值部分
                return ("", sqrtC)
            }
            // 有变量：所有变量的次数必须都是 2
            for (_, p) in it.powers { if p != 2 { return nil } }
            // 构造变量部分的字符串（不带系数，不带正负）
            var vars: [String] = []
            for (v, _) in it.powers.sorted(by: { $0.key < $1.key }) { vars.append(v) }
            return (vars.joined(), sqrtC)
        }

        guard let (v1s, c1) = checkSquareItem(i1), let (v2s, c2) = checkSquareItem(i2) else { return nil }
        // 至少一项要有变量
        if v1s.isEmpty && v2s.isEmpty { return nil }

        // 以正项为 A²，负项为 B²
        let posItem: PolyItem, negItem: PolyItem
        let posVars: String, negVars: String
        let posCoeff: Fraction, negCoeff: Fraction
        if i1.coefficient.numerator > 0 {
            posItem = i1; negItem = i2
            posVars = v1s; negVars = v2s
            posCoeff = c1; negCoeff = c2
        } else {
            posItem = i2; negItem = i1
            posVars = v2s; negVars = v1s
            posCoeff = c2; negCoeff = c1
        }

        // 构造 A = posCoeff * variables（不带"^2"）
        func formatA(_ coeff: Fraction, _ vars: String) -> String {
            if vars.isEmpty { return coeff.display }
            if coeff.numerator == coeff.denominator { return vars }
            if coeff.numerator == -coeff.denominator { return "-" + vars }
            return coeff.display + vars
        }
        let A = formatA(posCoeff, posVars)
        let B = formatA(negCoeff, negVars)

        var detailSteps: [String] = []
        detailSteps.append("公式: A² - B² = (A+B)(A-B)")
        detailSteps.append("A² = \(posItem.toString(sign: false)) → A = \(A)")
        detailSteps.append("B² = \(negItem.toString(sign: false)) → B = \(B)")
        let result = "(\(A)+\(B))(\(A)-\(B))"
        detailSteps.append("代入: (\(A)+\(B))(\(A)-\(B))")
        detailSteps.append("结果: = \(result)")
        return (result, detailSteps)
    }
    
    private func checkCubeFormulaWithSteps() -> (String, [String])? {
        if items.count != 4 { return nil }
        var degreeGroups: [Int: [PolyItem]] = [:]
        for item in items { let deg = item.totalDegree(); degreeGroups[deg, default: []].append(item) }
        let maxDeg = degreeGroups.keys.max() ?? 0
        if maxDeg < 3 { return nil }
        let cubicItems = degreeGroups[maxDeg] ?? []
        let quadItems = degreeGroups[maxDeg - 1] ?? []
        if cubicItems.count != 2 || quadItems.count != 2 { return nil }
        for ci in cubicItems { if abs(ci.coefficient.numerator) != ci.coefficient.denominator { return nil } }
        for qi in quadItems { if abs(qi.coefficient.numerator) != 3 * qi.coefficient.denominator { return nil } }
        let c1 = cubicItems[0], c2 = cubicItems[1]
        let aVar = extractBaseVar(c1)
        let bVar = extractBaseVar(c2)
        if aVar.isEmpty || bVar.isEmpty || aVar == bVar { return nil }
        for qi in quadItems { if qi.powers[aVar] == nil || qi.powers[bVar] == nil { return nil } }
        let allPos = quadItems[0].coefficient.numerator > 0 && quadItems[1].coefficient.numerator > 0
        let allNeg = quadItems[0].coefficient.numerator < 0 && quadItems[1].coefficient.numerator < 0
        var detailSteps: [String] = []
        detailSteps.append("公式: (A±B)³ = A³ ± 3A²B + 3AB² ± B³")
        detailSteps.append("A³ = \(c1.toString(sign: false)) → A = \(aVar)")
        detailSteps.append("B³ = \(c2.toString(sign: false)) → B = \(bVar)")
        detailSteps.append("中间项系数验证: ±3 (符合)")
        var result: String? = nil
        if allPos {
            detailSteps.append("符号均为正 → (A+B)³")
            result = "(\(aVar)+\(bVar))^3"
        } else if allNeg {
            detailSteps.append("符号均为负 → (A-B)³")
            result = "(\(aVar)-\(bVar))^3"
        }
        guard let r = result else { return nil }
        detailSteps.append("结果: = \(r)")
        return (r, detailSteps)
    }
    
    // 十字相乘带步骤
    private func crossMultiplyWithSteps() -> ([String], [String])? {
        guard items.count == 3 else { return nil }
        var groups: [Int: [PolyItem]] = [:]
        for item in items { groups[item.totalDegree(), default: []].append(item) }
        let maxDeg = groups.keys.max() ?? 0
        if maxDeg != 2 { return nil }
        let quadItems = groups[2] ?? []
        let linItems = groups[1] ?? []
        let constItems = groups[0] ?? []
        if quadItems.count != 1 || linItems.count != 1 || constItems.count != 1 { return nil }
        let a = quadItems[0], b = linItems[0], c = constItems[0]
        if a.powers.count != 1 { return nil }
        let v = a.powers.first!.key
        if a.powers.first!.value != 2 { return nil }
        if b.powers.count != 1 || b.powers.keys.first != v { return nil }
        if b.powers.first!.value != 1 { return nil }
        if c.powers.keys.contains(v) { return nil }
        
        let aCoeff = a.coefficient, bCoeff = b.coefficient, cCoeff = c.coefficient
        
        // 尝试单变量分解
        let isPure = a.powers.count == 1 && a.powers.keys.first == v && b.powers.count == 1 && b.powers.keys.first == v && c.powers.isEmpty
        if isPure {
            let poly = SingleVarPoly(coefficients: [cCoeff, bCoeff, aCoeff], variable: v)
            let (factors, detailSteps) = poly.factorizeWithSteps()
            return (factors, detailSteps)
        }
        return nil
    }
    
    private func formatTerm(_ coeff: Fraction, _ variable: String) -> String {
        if coeff.numerator == coeff.denominator { return variable }
        if coeff.numerator == -coeff.denominator { return "-" + variable }
        return "\(coeff.display)\(variable)"
    }
    
    private func extractBaseVar(_ item: PolyItem) -> String {
        if item.powers.count == 1 { return item.powers.first!.key }
        return ""
    }
    
    // 主元法带步骤
    private func principalVariableMethodWithSteps(_ v: String) -> ([String], [String]) {
        let maxPower = items.map { $0.power(of: v) }.max() ?? 0
        if maxPower == 0 { return ([toString()], ["无法以 \(v) 为主元"]) }
        if maxPower == 1 { return ([toString()], ["\(v) 次数为1，不可再分"]) }
        
        let isPure = items.allSatisfy { $0.powers.count == 1 && $0.powers.keys.first == v }
        if isPure {
            let coeffs = (0...maxPower).map { p -> Fraction in
                let matching = items.filter { $0.power(of: v) == p }
                if matching.isEmpty { return Fraction(numerator: 0, denominator: 1) }
                return matching[0].coefficient
            }
            let poly = SingleVarPoly(coefficients: coeffs, variable: v)
            let (factors, detailSteps) = poly.factorizeWithSteps()
            return (factors, detailSteps)
        }
        
        // 混合情况
        if maxPower == 2 {
            let aCoeff = items.filter { $0.power(of: v) == 2 }.first?.coefficient ?? Fraction(numerator: 0, denominator: 1)
            let bCoeff = items.filter { $0.power(of: v) == 1 }.first?.coefficient ?? Fraction(numerator: 0, denominator: 1)
            let cCoeff = items.filter { $0.power(of: v) == 0 }.first?.coefficient ?? Fraction(numerator: 0, denominator: 1)
            let four = Fraction(numerator: 4, denominator: 1)
            let disc = bCoeff * bCoeff - aCoeff * cCoeff * four
            
            var detailSteps: [String] = []
            detailSteps.append("按 \(v) 的次数分组: 二次项=\(aCoeff.display), 一次项=\(bCoeff.display), 常数项=\(cCoeff.display)")
            detailSteps.append("计算判别式 Δ = b²-4ac = \(bCoeff.display)² - 4×\(aCoeff.display)×\(cCoeff.display) = \(disc.display)")
            
            if disc.numerator < 0 {
                detailSteps.append("Δ < 0，在实数范围内不可分解")
                return ([toString()], detailSteps)
            }
            if let sqrtD = sqrtFraction(disc) {
                let twoA = aCoeff * Fraction(numerator: 2, denominator: 1)
                let r1 = (-bCoeff + sqrtD) / twoA
                let r2 = (-bCoeff - sqrtD) / twoA
                detailSteps.append("Δ = \(disc.display)，√Δ = \(sqrtD.display)")
                detailSteps.append("求根公式: x = (-b ± √Δ) / (2a)")
                detailSteps.append("x₁ = ((Fraction(numerator: -bCoeff.numerator, denominator: bCoeff.denominator).display) + \(sqrtD.display)) / \(twoA.display) = \(r1.display)")
                detailSteps.append("x₂ = ((Fraction(numerator: -bCoeff.numerator, denominator: bCoeff.denominator).display) - \(sqrtD.display)) / \(twoA.display) = \(r2.display)")
                let f1 = formatLinearTerm(v, r1)
                let f2 = formatLinearTerm(v, r2)
                var result: [String] = []
                if aCoeff.numerator != aCoeff.denominator || aCoeff.numerator < 0 { result.append(aCoeff.display) }
                result.append(f1)
                result.append(f2)
                detailSteps.append("= \(result.joined(separator: "×"))")
                return (result, detailSteps)
            } else {
                detailSteps.append("Δ = \(disc.display) 不是完全平方数，保留原式")
                return ([toString()], detailSteps)
            }
        }
        
        return ([toString()], ["以 \(v) 为主元无法分解"])
    }
    
    private func formatLinearTerm(_ v: String, _ root: Fraction) -> String {
        if root.numerator == 0 { return v }
        if root.denominator == 1 {
            let n = root.numerator
            return n > 0 ? "\(v)-\(n)" : "\(v)+\(-n)"
        }
        return "\(v)-\(root.display)"
    }
    
    // 分组分解
    private func groupDecomposeWithSteps() -> ([String], [String])? {
        if variables.count < 2 { return nil }
        let v1 = variables[0], v2 = variables[1]
        if let result = tryProductOfSumsWithSteps(v1, v2) {
            let (factors, detailSteps) = result
            return (factors, detailSteps)
        }
        return nil
    }
    
    private func tryProductOfSumsWithSteps(_ v1: String, _ v2: String) -> ([String], [String])? {
        func getCoeff(_ powers: [String: Int]) -> Fraction? {
            let matching = items.filter { item in
                for v in [v1, v2] { if item.powers[v] != powers[v, default: 0] { return false } }
                for (v, p) in item.powers where v != v1 && v != v2 { if p != 0 { return false } }
                return true
            }
            return matching.first?.coefficient
        }
        
        let c11 = getCoeff([v1: 1, v2: 1])
        let c10 = getCoeff([v1: 1])
        let c01 = getCoeff([v2: 1])
        let c00 = getCoeff([:])
        
        if let _ = c11, let x = c10, let y = c01, let c = c00 {
            if x * y == c {
                var detailSteps: [String] = []
                detailSteps.append("尝试分组: xy + ax + by + ab 形式")
                detailSteps.append("验证: a×b = \(x.display) × \(y.display) = \(c.display) = 常数项 ✓")
                detailSteps.append("= (x + b)(y + a)")
                let f1 = "\(v1)+\(y.display)"
                let f2 = "\(v2)+\(x.display)"
                detailSteps.append("= (\(f1))(\(f2))")
                return (["(\(f1))", "(\(f2))"], detailSteps)
            }
        }
        return nil
    }
    
    // 暴力枚举
    private func bruteForceFactorizeWithSteps() -> ([String], [String])? {
        if variables.count == 1 {
            let v = variables[0]
            let maxPower = items.map { $0.power(of: v) }.max() ?? 0
            if maxPower <= 3 {
                let coeffs = (0...maxPower).map { p -> Fraction in
                    let matching = items.filter { $0.power(of: v) == p }
                    if matching.isEmpty { return Fraction(numerator: 0, denominator: 1) }
                    return matching[0].coefficient
                }
                let poly = SingleVarPoly(coefficients: coeffs, variable: v)
                let (factors, detailSteps) = poly.factorizeWithSteps()
                if factors.count > 1 || (factors.count == 1 && factors[0] != poly.toString()) {
                    return (factors, detailSteps)
                }
            }
        }
        return nil
    }
    
    private func divideByCoefficient(_ g: Int64) -> MultiVarPolynomial {
        let newItems = items.map { item in
            PolyItem(coefficient: Fraction(numerator: item.coefficient.numerator / g, denominator: item.coefficient.denominator), powers: item.powers)
        }
        return MultiVarPolynomial(items: newItems)
    }
    
    private func divideByFactor(_ factor: [String: Int]) -> MultiVarPolynomial {
        let newItems = items.map { item in
            var newPowers = item.powers
            for (v, p) in factor {
                if let cur = newPowers[v] {
                    let np = cur - p
                    if np == 0 { newPowers.removeValue(forKey: v) }
                    else { newPowers[v] = np }
                }
            }
            return PolyItem(coefficient: item.coefficient, powers: newPowers)
        }
        return MultiVarPolynomial(items: newItems)
    }
    
    static func gcdInt(_ a: Int64, _ b: Int64) -> Int64 {
        var a = abs(a), b = abs(b)
        while b != 0 { let t = b; b = a % b; a = t }
        return a
    }
}

// 单变量多项式
struct SingleVarPoly {
    var coefficients: [Fraction]
    let variable: String
    
    var degree: Int { var c = coefficients; while c.count > 1 && c.last?.numerator == 0 { c.removeLast() }; return c.count - 1 }
    var isZero: Bool { coefficients.allSatisfy { $0.numerator == 0 } }
    
    static func divide(_ a: SingleVarPoly, by b: SingleVarPoly) -> (quotient: SingleVarPoly, remainder: SingleVarPoly) {
        if b.isZero { return (a, SingleVarPoly(coefficients: [Fraction(numerator: 0, denominator: 1)], variable: a.variable)) }
        var rem = a.coefficients
        let bCoeffs = b.coefficients
        let bDeg = b.degree
        let degDiff = a.degree - bDeg
        if degDiff < 0 { return (SingleVarPoly(coefficients: [Fraction(numerator: 0, denominator: 1)], variable: a.variable), a) }
        var quot = [Fraction](repeating: Fraction(numerator: 0, denominator: 1), count: degDiff + 1)
        for i in stride(from: degDiff, through: 0, by: -1) {
            let leadRem = rem[i + bDeg]
            let leadB = bCoeffs[bDeg]
            if leadB.numerator == 0 { continue }
            let q = leadRem / leadB
            quot[i] = q
            for j in 0...bDeg { rem[i + j] = rem[i + j] - q * bCoeffs[j] }
        }
        while rem.count > 1 && rem.last?.numerator == 0 { rem.removeLast() }
        while quot.count > 1 && quot.last?.numerator == 0 { quot.removeLast() }
        return (SingleVarPoly(coefficients: quot, variable: a.variable), SingleVarPoly(coefficients: rem, variable: a.variable))
    }
    
    func evaluate(_ x: Fraction) -> Fraction {
        var result = Fraction(numerator: 0, denominator: 1)
        for c in coefficients.reversed() { result = result * x + c }
        return result
    }
    
    func findRationalRoots() -> [Fraction] {
        guard !isZero, degree > 0 else { return [] }
        let leading = coefficients[degree], constant = coefficients[0]
        let aFactors = divisors(abs(constant.numerator)), bFactors = divisors(abs(leading.numerator))
        var roots: [Fraction] = [], seen: Set<String> = []
        for a in aFactors {
            for b in bFactors {
                for sign in [Int64(1), Int64(-1)] {
                    let root = Fraction(numerator: sign * a, denominator: b)
                    let key = "\(root.numerator)/\(root.denominator)"
                    if seen.contains(key) { continue }
                    seen.insert(key)
                    if evaluate(root).numerator == 0 { roots.append(root) }
                }
            }
        }
        return roots
    }
    
    func toString() -> String {
        if isZero { return "0" }
        var parts: [String] = []
        for (i, c) in coefficients.enumerated() {
            if c.numerator == 0 { continue }
            let absNum = abs(c.numerator)
            let absCoeffStr = absNum == 1 && i > 0 && c.denominator == 1 ? "" : c.display
            let xPart = i == 0 ? "" : (i == 1 ? variable : "\(variable)^\(i)")
            if i == 0 { parts.append(c.numerator < 0 ? "-\(absCoeffStr)" : "\(absCoeffStr)") }
            else { parts.append("\(c.numerator < 0 ? "-" : "+")\(absCoeffStr)\(xPart)") }
        }
        return parts.joined(separator: "")
    }
    
    func formatLinearFactor(_ root: Fraction) -> String {
        if root.numerator == 0 { return variable }
        if root.denominator == 1 {
            let n = root.numerator
            return n > 0 ? "\(variable)-\(n)" : "\(variable)+\(-n)"
        }
        return "\(variable)-\(root.display)"
    }
    
    func factorize() -> [String] {
        let (factors, _) = factorizeWithSteps()
        return factors
    }
    
    func factorizeWithSteps() -> ([String], [String]) {
        if isZero { return (["0"], ["原式为 0"]) }
        if degree <= 0 { return ([coefficients[0].display], ["已为常数项"]) }
        
        var poly = self
        var factors: [String] = []
        var steps: [String] = []
        steps.append("多项式: \(poly.toString())")
        
        // 提取GCD
        if let leading = poly.coefficients.last {
            var g = abs(leading.numerator)
            for c in poly.coefficients { g = MultiVarPolynomial.gcdInt(g, abs(c.numerator)) }
            if g > 1 {
                factors.append("\(g)")
                poly = SingleVarPoly(coefficients: poly.coefficients.map { Fraction(numerator: $0.numerator / Int64(g), denominator: $0.denominator / Int64(g)) }, variable: poly.variable)
                steps.append("提取公因数 \(g): = \(g) × (\(poly.toString()))")
            }
        }
        
        // 有理根定理
        let roots = poly.findRationalRoots()
        var mults: [String: Int] = [:]
        if !roots.isEmpty {
            steps.append("【有理根定理】常数项=\(coefficients[0].display), 最高项系数=\(coefficients[degree].display)")
            steps.append("可能的有理根 = ±(常数项因数)/(最高项因数)")
        }
        for root in roots {
            let divisor = SingleVarPoly(coefficients: [Fraction(numerator: -root.numerator, denominator: root.denominator), Fraction(numerator: 1, denominator: 1)], variable: variable)
            let (q, r) = SingleVarPoly.divide(poly, by: divisor)
            if r.isZero {
                poly = q
                let factorStr = poly.formatLinearFactor(root)
                steps.append("试根: \(variable) = \(root.display) → 余数为0 ✓")
                steps.append("综合除法: ÷ (\(formatLinearFactor(root))) → 商 = \(poly.toString())")
                mults[factorStr] = (mults[factorStr] ?? 0) + 1
                if poly.degree == 0 { break }
            }
        }
        for (factor, mult) in mults {
            factors.append(mult > 1 ? "(\(factor))^\(mult)" : "(\(factor))")
        }
        
        // 二次判别式
        if poly.degree == 2 {
            let a = poly.coefficients[2], b = poly.coefficients[1], c = poly.coefficients[0]
            let four = Fraction(numerator: 4, denominator: 1)
            let disc = b * b - a * c * four
            steps.append("【求根公式】对于 \(poly.toString())")
            steps.append("Δ = b²-4ac = \(b.display)²-4×\(a.display)×\(c.display) = \(disc.display)")
            if disc.numerator < 0 {
                steps.append("Δ < 0，实数范围内不可分解")
                factors.append("(\(poly.toString()))")
            } else if disc.numerator == 0 {
                let r = b / (a * Fraction(numerator: 2, denominator: 1))
                steps.append("Δ = 0，有两个相等实根: \(variable) = \(r.display)")
                factors.append("(\(poly.formatLinearFactor(r)))^2")
            } else if let sqrtD = sqrtFraction(disc) {
                let twoA = a * Fraction(numerator: 2, denominator: 1)
                let r1 = (-b + sqrtD) / twoA, r2 = (-b - sqrtD) / twoA
                steps.append("√Δ = \(sqrtD.display)")
                steps.append("x₁ = ((Fraction(numerator: -b.numerator, denominator: b.denominator).display) + \(sqrtD.display)) / \(twoA.display) = \(r1.display)")
                steps.append("x₂ = ((Fraction(numerator: -b.numerator, denominator: b.denominator).display) - \(sqrtD.display)) / \(twoA.display) = \(r2.display)")
                factors.append("(\(poly.formatLinearFactor(r1)))")
                factors.append("(\(poly.formatLinearFactor(r2)))")
            } else {
                steps.append("Δ = \(disc.display) 不是完全平方数，保留原式")
                factors.append("(\(poly.toString()))")
            }
        } else if poly.degree > 0 {
            factors.append("(\(poly.toString()))")
        }
        
        let final = factors.joined(separator: "×")
        steps.append("最终: = \(final)")
        return (factors, steps)
    }
}

func formatFactor(_ factor: [String: Int]) -> String {
    var parts: [String] = []
    for (v, p) in factor.sorted(by: { $0.key < $1.key }) { parts.append(p == 1 ? v : "\(v)^\(p)") }
    return parts.joined()
}

func divisors(_ n: Int64) -> [Int64] {
    if n == 0 { return [1] }
    var result: [Int64] = []
    let absN = abs(n)
    var i: Int64 = 1
    while i * i <= absN {
        if absN % i == 0 { result.append(i); if i != absN / i { result.append(absN / i) } }
        i += 1
    }
    return result.sorted()
}

func sqrtFraction(_ frac: Fraction) -> Fraction? {
    let num = frac.numerator, den = frac.denominator
    if num < 0 { return nil }
    let numSqrt = Int64(sqrt(Double(num))), denSqrt = Int64(sqrt(Double(den)))
    if numSqrt * numSqrt == num && denSqrt * denSqrt == den { return Fraction(numerator: numSqrt, denominator: denSqrt) }
    let numDouble = Double(num) / Double(den)
    let result = sqrt(numDouble)
    if abs(result * result - numDouble) < 1e-10 { return Fraction.fromDouble(result) }
    return nil
}
