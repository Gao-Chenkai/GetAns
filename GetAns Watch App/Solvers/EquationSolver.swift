
import Foundation

struct QuadraticSolution {
    let x1: Double?
    let x2: Double?
    let description: String
    let steps: [String]
}

struct LinearSystemSolution {
    let x: Double?
    let y: Double?
    let description: String
    let steps: [String]
}

struct FractionalSolution {
    let x: Double?
    let description: String
    let isValid: Bool
    let steps: [String]
}
enum DiophantineSolType: Equatable {
    case allIntegers
    case positiveIntegers
    case naturalNumbers
    case range(xMin: Int, xMax: Int, yMin: Int, yMax: Int)
}

struct DiophantineSolution {
    let hasSolution: Bool
    let description: String
    let steps: [String]
    let generalX: String?
    let generalY: String?
    let sampleSolutions: [(x: Int, y: Int)]
}

class EquationSolver {
    
    static func solveQuadratic(a: Double, b: Double, c: Double) -> QuadraticSolution {
        if a == 0 {
            return QuadraticSolution(x1: nil, x2: nil, description: "a不能为0，这不是一元二次方程", steps: ["a = 0，方程退化为一元一次方程"])
        }
        
        var steps: [String] = []
        steps.append("方程: \(formatCoeff(a))x² \(formatSign(b))x \(formatSign(c)) = 0")
        steps.append("其中 a=\(a), b=\(b), c=\(c)")
        
        let discriminant = b * b - 4 * a * c
        
        steps.append("计算判别式: Δ = b² - 4ac")
        steps.append("Δ = (\(b))² - 4 × (\(a)) × (\(c))")
        steps.append("Δ = \(b*b) - \(4*a*c) = \(discriminant)")
        
        if discriminant > 0 {
            let x1 = (-b + sqrt(discriminant)) / (2 * a)
            let x2 = (-b - sqrt(discriminant)) / (2 * a)
            steps.append("Δ > 0，方程有两个不相等的实数根")
            steps.append("求根公式: x = (-b ± √Δ) / (2a)")
            steps.append("x = (\(-b) ± √\(discriminant)) / (2 × \(a))")
            steps.append("x = (\(-b) ± \(String(format: "%.4f", sqrt(discriminant)))) / \(2*a)")
            steps.append("x₁ = (\(-b) + \(String(format: "%.4f", sqrt(discriminant)))) / \(2*a) = \(String(format: "%.4f", x1))")
            steps.append("x₂ = (\(-b) - \(String(format: "%.4f", sqrt(discriminant)))) / \(2*a) = \(String(format: "%.4f", x2))")
            return QuadraticSolution(x1: x1, x2: x2, description: "有两个不相等的实数根", steps: steps)
        } else if discriminant == 0 {
            let x = -b / (2 * a)
            steps.append("Δ = 0，方程有两个相等的实数根")
            steps.append("x = -b / (2a) = \(-b) / \(2*a) = \(String(format: "%.4f", x))")
            return QuadraticSolution(x1: x, x2: x, description: "有两个相等的实数根", steps: steps)
        } else {
            steps.append("Δ < 0，方程没有实数根")
            steps.append("在实数范围内无解")
            return QuadraticSolution(x1: nil, x2: nil, description: "没有实数根，判别式小于0", steps: steps)
        }
    }
    
    static func solveLinearSystem(a1: Double, b1: Double, c1: Double, a2: Double, b2: Double, c2: Double) -> LinearSystemSolution {
        var steps: [String] = []
        steps.append("方程组:")
        steps.append("① \(formatCoeff(a1))x \(formatSign(b1))y = \(c1)")
        steps.append("② \(formatCoeff(a2))x \(formatSign(b2))y = \(c2)")
        
        let determinant = a1 * b2 - a2 * b1
        
        steps.append("【行列式法（克莱姆法则）】")
        steps.append("计算系数行列式 D = a₁b₂ - a₂b₁")
        steps.append("D = \(a1) × \(b2) - \(a2) × \(b1)")
        steps.append("D = \(a1 * b2) - \(a2 * b1) = \(determinant)")
        
        if determinant == 0 {
            let check = a1 * c2 - a2 * c1
            steps.append("D = 0，方程组无唯一解")
            if check == 0 {
                steps.append("验证: a₁c₂ - a₂c₁ = \(a1)×\(c2) - \(a2)×\(c1) = \(check) = 0")
                steps.append("两方程成比例，有无穷多解")
                return LinearSystemSolution(x: nil, y: nil, description: "有无穷多解", steps: steps)
            } else {
                steps.append("验证: a₁c₂ - a₂c₁ = \(a1)×\(c2) - \(a2)×\(c1) = \(check) ≠ 0")
                steps.append("两方程矛盾，无解")
                return LinearSystemSolution(x: nil, y: nil, description: "无解", steps: steps)
            }
        } else {
            let x = (c1 * b2 - c2 * b1) / determinant
            let y = (a1 * c2 - a2 * c1) / determinant
            
            steps.append("D ≠ 0，方程组有唯一解")
            steps.append("")
            steps.append("计算 Dx = c₁b₂ - c₂b₁")
            steps.append("Dx = \(c1) × \(b2) - \(c2) × \(b1)")
            steps.append("Dx = \(c1 * b2) - \(c2 * b1) = \(c1 * b2 - c2 * b1)")
            steps.append("x = Dx / D = \(c1 * b2 - c2 * b1) / \(determinant) = \(String(format: "%.4f", x))")
            steps.append("")
            steps.append("计算 Dy = a₁c₂ - a₂c₁")
            steps.append("Dy = \(a1) × \(c2) - \(a2) × \(c1)")
            steps.append("Dy = \(a1 * c2) - \(a2 * c1) = \(a1 * c2 - a2 * c1)")
            steps.append("y = Dy / D = \(a1 * c2 - a2 * c1) / \(determinant) = \(String(format: "%.4f", y))")
            steps.append("")
            steps.append("【验算】")
            let check1 = a1 * x + b1 * y
            let check2 = a2 * x + b2 * y
            steps.append("代入①: \(a1)×\(String(format: "%.4f", x)) + \(b1)×\(String(format: "%.4f", y)) = \(String(format: "%.4f", check1)) (应等于 \(c1))")
            steps.append("代入②: \(a2)×\(String(format: "%.4f", x)) + \(b2)×\(String(format: "%.4f", y)) = \(String(format: "%.4f", check2)) (应等于 \(c2))")
            
            return LinearSystemSolution(x: x, y: y, description: "有唯一解", steps: steps)
        }
    }
    
    static func solveFractional(numeratorA: Double, numeratorB: Double, denominator: Double, constant: Double) -> FractionalSolution {
        // 方程: (ax + b) / (x + d) = c
        // 去分母: ax + b = c(x + d)
        // 展开: ax + b = cx + cd
        // 移项: ax - cx = cd - b
        // 合并: (a - c)x = cd - b
        // 解: x = (cd - b) / (a - c)
        // 检验: x ≠ -d
        
        var steps: [String] = []
        steps.append("方程: (\(formatCoeff(numeratorA))x \(formatSign(numeratorB))) / (x \(formatSign(denominator))) = \(constant)")
        
        if abs(numeratorA - constant) < 0.0001 {
            steps.append("【去分母】")
            steps.append("两边同乘以 (x \(formatSign(denominator)))")
            steps.append("\(formatCoeff(numeratorA))x \(formatSign(numeratorB)) = \(constant)(x \(formatSign(denominator)))")
            steps.append("展开: \(formatCoeff(numeratorA))x \(formatSign(numeratorB)) = \(formatCoeff(constant))x \(formatSign(constant * denominator))")
            steps.append("移项: (\(numeratorA) - \(constant))x = \(constant * denominator) - \(numeratorB)")
            steps.append("0x = \(constant * denominator - numeratorB)")
            if abs(constant * denominator - numeratorB) < 0.0001 {
                steps.append("0 = 0，方程恒成立")
                steps.append("但需满足 x \(formatSign(denominator)) ≠ 0，即 x ≠ \(-denominator)")
                return FractionalSolution(x: nil, description: "方程恒成立，但x ≠ \(-denominator)", isValid: false, steps: steps)
            } else {
                steps.append("0 ≠ \(constant * denominator - numeratorB)，矛盾")
                return FractionalSolution(x: nil, description: "方程无解", isValid: false, steps: steps)
            }
        }
        
        steps.append("【去分母】")
        steps.append("两边同乘以 (x \(formatSign(denominator)))")
        steps.append("\(formatCoeff(numeratorA))x \(formatSign(numeratorB)) = \(constant)(x \(formatSign(denominator)))")
        
        steps.append("【展开】")
        steps.append("\(formatCoeff(numeratorA))x \(formatSign(numeratorB)) = \(formatCoeff(constant))x \(formatSign(constant * denominator))")
        
        steps.append("【移项】")
        steps.append("\(formatCoeff(numeratorA))x - \(formatCoeff(constant))x = \(constant * denominator) - \(numeratorB)")
        
        let newA = numeratorA - constant
        let newB = constant * denominator - numeratorB
        steps.append("【合并同类项】")
        steps.append("(\(numeratorA) - \(constant))x = \(constant * denominator) - \(numeratorB)")
        steps.append("\(newA)x = \(newB)")
        
        if abs(newA) < 0.0001 {
            if abs(newB) < 0.0001 {
                steps.append("0x = 0，方程恒成立，但需满足 x ≠ \(-denominator)")
                return FractionalSolution(x: nil, description: "方程恒成立，但x ≠ \(-denominator)", isValid: false, steps: steps)
            } else {
                steps.append("0x = \(newB) ≠ 0，矛盾，无解")
                return FractionalSolution(x: nil, description: "方程无解", isValid: false, steps: steps)
            }
        }
        
        let x = newB / newA
        steps.append("【求解】")
        steps.append("x = \(newB) / \(newA) = \(String(format: "%.4f", x))")
        
        steps.append("【验根】")
        steps.append("检验: x + \(denominator) ≠ 0")
        steps.append("\(String(format: "%.4f", x)) + \(denominator) = \(String(format: "%.4f", x + denominator))")
        if abs(x + denominator) < 0.0001 {
            steps.append("分母为0，此解无效（增根）")
            return FractionalSolution(x: nil, description: "解使分母为0，是增根，无效", isValid: false, steps: steps)
        }
        steps.append("分母不为0，解有效")
        
        // 验算原方程
        let leftNum = numeratorA * x + numeratorB
        let leftDen = x + denominator
        let leftValue = leftNum / leftDen
        steps.append("【代入验算】")
        steps.append("左边 = (\(numeratorA) × \(String(format: "%.4f", x)) + \(numeratorB)) / (\(String(format: "%.4f", x)) + \(denominator))")
        steps.append("左边 = \(String(format: "%.4f", leftNum)) / \(String(format: "%.4f", leftDen)) = \(String(format: "%.4f", leftValue))")
        steps.append("右边 = \(constant)")
        if abs(leftValue - constant) < 0.001 {
            steps.append("左边 = 右边 ✓")
        } else {
            steps.append("左边 ≠ 右边，可能存在计算误差")
        }
        
        return FractionalSolution(x: x, description: "有解", isValid: true, steps: steps)
    }
    
    // MARK: - 不定方程 (Diophantine equation) ax + by = c
    
    /// Extended Euclidean Algorithm: returns (gcd, x, y) such that a*x + b*y = gcd(a, b)
    private static func extendedGCD(_ a: Int, _ b: Int) -> (gcd: Int, x: Int, y: Int) {
        if b == 0 { return (abs(a), a >= 0 ? 1 : -1, 0) }
        let (g, x1, y1) = extendedGCD(b, a % b)
        return (g, y1, x1 - (a / b) * y1)
    }
    
    static func solveDiophantine(a: Int, b: Int, c: Int, solType: DiophantineSolType) -> DiophantineSolution {
        var steps: [String] = []
        steps.append("方程: \(a)x + (\(b))y = \(c)")
        steps.append("")
        
        // Edge cases: a=0 or b=0
        guard a != 0 || b != 0 else {
            if c == 0 {
                steps.append("0x + 0y = 0，恒成立，任意整数对 (x, y) 均为解")
                return DiophantineSolution(hasSolution: true, description: "无穷多解（恒等式）", steps: steps,
                                           generalX: "x = t (t ∈ Z)", generalY: "y = s (s ∈ Z)", sampleSolutions: [])
            } else {
                steps.append("0x + 0y = \(c) ≠ 0，矛盾，无解")
                return DiophantineSolution(hasSolution: false, description: "无解", steps: steps,
                                           generalX: nil, generalY: nil, sampleSolutions: [])
            }
        }
        
        if a == 0 {
            steps.append("a = 0，方程退化为 \(b)y = \(c)")
            if c % b == 0 {
                let y0 = c / b
                steps.append("y = \(c) / \(b) = \(y0)")
                steps.append("x 可取任意整数")
                var samples: [(Int, Int)] = []
                for t in 0..<5 { samples.append((t, y0)) }
                return DiophantineSolution(hasSolution: true, description: "a=0，y 唯一确定，x 任意", steps: steps,
                                           generalX: "x = t (t ∈ Z)", generalY: "y = \(y0)", sampleSolutions: samples)
            } else {
                steps.append("\(c) 不能被 \(b) 整除，无整数解")
                return DiophantineSolution(hasSolution: false, description: "无解", steps: steps,
                                           generalX: nil, generalY: nil, sampleSolutions: [])
            }
        }
        
        if b == 0 {
            steps.append("b = 0，方程退化为 \(a)x = \(c)")
            if c % a == 0 {
                let x0 = c / a
                steps.append("x = \(c) / \(a) = \(x0)")
                steps.append("y 可取任意整数")
                var samples: [(Int, Int)] = []
                for t in 0..<5 { samples.append((x0, t)) }
                return DiophantineSolution(hasSolution: true, description: "b=0，x 唯一确定，y 任意", steps: steps,
                                           generalX: "x = \(x0)", generalY: "y = t (t ∈ Z)", sampleSolutions: samples)
            } else {
                steps.append("\(c) 不能被 \(a) 整除，无整数解")
                return DiophantineSolution(hasSolution: false, description: "无解", steps: steps,
                                           generalX: nil, generalY: nil, sampleSolutions: [])
            }
        }
        
        // General case: a ≠ 0 and b ≠ 0
        steps.append("【扩展欧几里得算法】")
        steps.append("求 gcd(\(a), \(b)) 及 Bézout 系数")
        
        let (g, x0, y0) = extendedGCD(abs(a), abs(b))
        let signA = a < 0 ? -1 : 1
        let signB = b < 0 ? -1 : 1
        
        steps.append("gcd(\(abs(a)), \(abs(b))) = \(g)")
        steps.append("Bézout 恒等式: (\(abs(a)))×\(x0) + (\(abs(b)))×\(y0) = \(g)")
        
        if c % g != 0 {
            steps.append("")
            steps.append("【可解性判断】")
            steps.append("c = \(c), gcd = \(g)")
            steps.append("c % gcd = \(c) % \(g) = \(c % g) ≠ 0")
            steps.append("c 不能被 gcd(a, b) 整除，方程无整数解")
            return DiophantineSolution(hasSolution: false, description: "无整数解（c 不能被 gcd(a, b) 整除）",
                                       steps: steps, generalX: nil, generalY: nil, sampleSolutions: [])
        }
        
        steps.append("")
        steps.append("【可解性判断】")
        steps.append("c = \(c), gcd = \(g)")
        steps.append("c % gcd = \(c) % \(g) = 0，方程有整数解")
        
        let factor = c / g
        let xp = x0 * signA * factor
        let yp = y0 * signB * factor
        let stepA = b / g
        let stepB = -(a / g)
        
        steps.append("")
        steps.append("【求特解】")
        steps.append("特解 x₀ = \(x0) × \(signA) × (\(c)/\(g)) = \(xp)")
        steps.append("特解 y₀ = \(y0) × \(signB) × (\(c)/\(g)) = \(yp)")
        steps.append("验证: \(a)×\(xp) + (\(b))×\(yp) = \(a*xp + b*yp) = c ✓")
        
        steps.append("")
        steps.append("【通解公式】")
        let bOverG = stepA
        let aOverG = abs(a / g)
        let aSign = stepB > 0 ? "+" : "-"
        
        if bOverG >= 0 {
            steps.append("x = \(xp) + \(bOverG)t")
        } else {
            steps.append("x = \(xp) - \(abs(bOverG))t")
        }
        if stepB >= 0 {
            steps.append("y = \(yp) + \(stepB)t")
        } else {
            steps.append("y = \(yp) - \(abs(stepB))t")
        }
        steps.append("其中 t 为任意整数")
        
        let generalX = bOverG >= 0 ? "x = \(xp) + \(bOverG)t" : "x = \(xp) - \(abs(bOverG))t"
        let generalY = stepB >= 0 ? "y = \(yp) + \(stepB)t" : "y = \(yp) - \(abs(stepB))t"
        
        // Collect solutions based on solType
        steps.append("")
        var sampleSolutions: [(x: Int, y: Int)] = []
        var description = ""
        
        switch solType {
        case .allIntegers:
            steps.append("【整数解示例】（取 t = 0, ±1, ±2）")
            description = "有无限组整数解（全部整数）"
            for t in -2...2 {
                let x = xp + bOverG * t
                let y = yp + stepB * t
                sampleSolutions.append((x, y))
                steps.append("t = \(t >= 0 ? " \(t)" : "\(t)") → x = \(x), y = \(y)")
            }
            
        case .positiveIntegers:
            steps.append("【正整数解】（x > 0, y > 0）")
            description = findAndDescribe(solType: solType, xp: xp, yp: yp, stepA: bOverG, stepB: stepB, into: &sampleSolutions, steps: &steps)
            
        case .naturalNumbers:
            steps.append("【自然数解】（x ≥ 0, y ≥ 0）")
            description = findAndDescribe(solType: solType, xp: xp, yp: yp, stepA: bOverG, stepB: stepB, into: &sampleSolutions, steps: &steps)
            
        case .range(let xMin, let xMax, let yMin, let yMax):
            steps.append("【指定范围解】（x ∈ [\(xMin), \(xMax)], y ∈ [\(yMin), \(yMax)]）")
            description = findAndDescribe(solType: solType, xp: xp, yp: yp, stepA: bOverG, stepB: stepB, into: &sampleSolutions, steps: &steps)
        }
        
        return DiophantineSolution(hasSolution: true, description: description, steps: steps,
                                   generalX: generalX, generalY: generalY, sampleSolutions: sampleSolutions)
    }
    
    private static func findAndDescribe(solType: DiophantineSolType, xp: Int, yp: Int,
                                         stepA: Int, stepB: Int, into samples: inout [(x: Int, y: Int)],
                                         steps: inout [String]) -> String {
        let tMin, tMax: Int
        var xCond = ""
        var yCond = ""
        
        switch solType {
        case .allIntegers:
            tMin = -5; tMax = 5
        case .positiveIntegers:
            xCond = "> 0"; yCond = "> 0"
            (tMin, tMax) = tRange(xp: xp, yp: yp, stepA: stepA, stepB: stepB, xMin: 1, xMax: Int.max, yMin: 1, yMax: Int.max)
        case .naturalNumbers:
            xCond = "≥ 0"; yCond = "≥ 0"
            (tMin, tMax) = tRange(xp: xp, yp: yp, stepA: stepA, stepB: stepB, xMin: 0, xMax: Int.max, yMin: 0, yMax: Int.max)
        case .range(let xMin, let xMax, let yMin, let yMax):
            xCond = "∈ [\(xMin), \(xMax)]"; yCond = "∈ [\(yMin), \(yMax)]"
            (tMin, tMax) = tRange(xp: xp, yp: yp, stepA: stepA, stepB: stepB, xMin: xMin, xMax: xMax, yMin: yMin, yMax: yMax)
        }
        
        if solType != .allIntegers {
            steps.append("由 x \(xCond), y \(yCond) 求 t 范围：")
            if stepA > 0 {
                steps.append("t ≥ ceil((\(xCond.contains(">") ? "1" : "0") - \(xp)) / \(stepA))")
                steps.append("t ≤ floor((∞ - \(xp)) / \(stepA))")
            } else if stepA < 0 {
                steps.append("t ≤ floor((\(xCond.contains(">") ? "1" : "0") - \(xp)) / \(stepA))")
                steps.append("t ≥ ceil((∞ - \(xp)) / \(stepA))")
            }
        }
        
        if tMin > tMax {
            steps.append("t ∈ [\(tMin), \(tMax)] 为空，无满足条件的解")
            return "无满足条件的解"
        }
        
        let count: Int
        let isInfinite: Bool
        if tMax == Int.max || tMin == Int.min {
            isInfinite = true
            count = 0
        } else {
            isInfinite = false
            count = tMax - tMin + 1
        }
        if isInfinite {
            steps.append("t ∈ [\(tMin), +∞)，有无穷多组解")
        } else {
            steps.append("t ∈ [\(tMin), \(tMax)]，共 \(count) 组解")
        }
        
        let showCount: Int
        if isInfinite {
            showCount = 20
            steps.append("以下展示前 \(showCount) 组解：")
        } else {
            showCount = min(count, 20)
            if showCount < count {
                steps.append("以下展示前 \(showCount) 组解：")
            }
        }
        
        for t in tMin..<(tMin + showCount) {
            let x = xp + stepA * t
            let y = yp + stepB * t
            samples.append((x, y))
            steps.append("t = \(t) → x = \(x), y = \(y)")
        }
        
        if isInfinite {
            if solType == .positiveIntegers {
                return "有无穷多组正整数解"
            } else if solType == .naturalNumbers {
                return "有无穷多组自然数解"
            } else {
                return "范围过大，有无穷多组解"
            }
        } else {
            if solType == .positiveIntegers {
                return "有 \(count) 组正整数解"
            } else if solType == .naturalNumbers {
                return "有 \(count) 组自然数解"
            } else {
                return "范围内有 \(count) 组解"
            }
        }
    }
    
    private static func tRange(xp: Int, yp: Int, stepA: Int, stepB: Int,
                                xMin: Int, xMax: Int, yMin: Int, yMax: Int) -> (Int, Int) {
        var tLo = Int.min
        var tHi = Int.max
        
        if stepA > 0 {
            let lo = ceilDiv(xMin - xp, stepA)
            tLo = max(tLo, lo)
            if xMax < Int.max {
                let hi = floorDiv(xMax - xp, stepA)
                tHi = min(tHi, hi)
            }
        } else if stepA < 0 {
            let hi = floorDiv(xMin - xp, stepA)
            tHi = min(tHi, hi)
            if xMax < Int.max {
                let lo = ceilDiv(xMax - xp, stepA)
                tLo = max(tLo, lo)
            }
        }
        
        if stepB > 0 {
            let lo = ceilDiv(yMin - yp, stepB)
            tLo = max(tLo, lo)
            if yMax < Int.max {
                let hi = floorDiv(yMax - yp, stepB)
                tHi = min(tHi, hi)
            }
        } else if stepB < 0 {
            let hi = floorDiv(yMin - yp, stepB)
            tHi = min(tHi, hi)
            if yMax < Int.max {
                let lo = ceilDiv(yMax - yp, stepB)
                tLo = max(tLo, lo)
            }
        }
        
        return (tLo, tHi)
    }
    
    private static func ceilDiv(_ num: Int, _ den: Int) -> Int {
        let q = num / den
        let r = num % den
        if r != 0 && (num > 0) == (den > 0) { return q + 1 }
        return q
    }
    
    private static func floorDiv(_ num: Int, _ den: Int) -> Int {
        let q = num / den
        let r = num % den
        if r != 0 && (num > 0) != (den > 0) { return q - 1 }
        return q
    }
    
    // 辅助格式化
    private static func formatCoeff(_ value: Double) -> String {
        if value == 1 { return "" }
        if value == -1 { return "-" }
        return String(format: "%g", value)
    }
    
    private static func formatSign(_ value: Double) -> String {
        if value >= 0 {
            return "+\(formatCoeff(value))"
        } else {
            return "-\(formatCoeff(abs(value)))"
        }
    }
}
