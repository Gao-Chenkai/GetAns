import Foundation

struct FreeModeResult {
    let values: [Fraction]
    let rawValues: [Double]
    let description: String
    let success: Bool
}

class FreeModeSolver {
    
    static func solve(leftExpression: String, rightExpression: String, variables: [String]) -> FreeModeResult {
        guard !variables.isEmpty, variables.count <= 3 else {
            return FreeModeResult(values: [], rawValues: [], description: "请输入1-3个未知数", success: false)
        }
        
        guard let leftExpr = MathExpression(expression: leftExpression, variables: variables) else {
            return FreeModeResult(values: [], rawValues: [], description: "左侧表达式解析失败", success: false)
        }
        
        guard let rightExpr = MathExpression(expression: rightExpression, variables: variables) else {
            return FreeModeResult(values: [], rawValues: [], description: "右侧表达式解析失败", success: false)
        }
        
        let function: ([Double]) -> Double = { values in
            let lv = leftExpr.evaluate(values: values)
            let rv = rightExpr.evaluate(values: values)
            if lv.isNaN || lv.isInfinite || rv.isNaN || rv.isInfinite {
                return Double.nan
            }
            return lv - rv
        }
        
        if variables.count == 1 {
            if let value = solveSingleVariable(function: function) {
                let frac = Fraction.fromDouble(value)
                return FreeModeResult(values: [frac], rawValues: [value], description: "解", success: true)
            } else {
                return FreeModeResult(values: [], rawValues: [], description: "未找到解", success: false)
            }
        } else if variables.count == 2 {
            if let values = solveTwoVariables(function: function) {
                let fracs = values.map { Fraction.fromDouble($0) }
                return FreeModeResult(values: fracs, rawValues: values, description: "解", success: true)
            } else {
                return FreeModeResult(values: [], rawValues: [], description: "未找到解", success: false)
            }
        } else {
            if let values = solveMultiVariable(function: function, count: variables.count) {
                let fracs = values.map { Fraction.fromDouble($0) }
                return FreeModeResult(values: fracs, rawValues: values, description: "解", success: true)
            } else {
                return FreeModeResult(values: [], rawValues: [], description: "未找到解", success: false)
            }
        }
    }
    
    private static func isValid(_ x: Double) -> Bool {
        return !x.isNaN && !x.isInfinite
    }
    
    private static func solveSingleVariable(function: ([Double]) -> Double) -> Double? {
        // 网格搜索 - 找符号变化
        let gridPoints = 200
        let range: Double = 50.0
        var bestX: Double? = nil
        var bestF: Double = Double.infinity
        
        var prevX: Double? = nil
        var prevF: Double? = nil
        
        for i in 0...gridPoints {
            let x = -range + 2 * range * Double(i) / Double(gridPoints)
            let f = function([x])
            if !isValid(f) {
                prevX = nil
                prevF = nil
                continue
            }
            
            if abs(f) < 1e-10 {
                return x
            }
            
            if let px = prevX, let pf = prevF {
                if pf * f < 0 {
                    if let result = bisection(function: { function([$0]) }, a: px, b: x) {
                        return result
                    }
                }
            }
            
            if abs(f) < bestF {
                bestF = abs(f)
                bestX = x
            }
            
            prevX = x
            prevF = f
        }
        
        // 如果没找到零点，用 Newton-Raphson 在最佳点附近搜索
        if let bx = bestX {
            for delta in [0.0, 0.1, -0.1, 0.5, -0.5, 1.0, -1.0] {
                if let result = newtonRaphson(function: { function([$0]) }, x0: bx + delta) {
                    return result
                }
            }
        }
        
        // 最后尝试二分法
        for range in [(-100.0, 100.0), (-10.0, 10.0), (-1.0, 1.0), (0.001, 10.0), (-10.0, -0.001)] {
            if let result = bisection(function: { function([$0]) }, a: range.0, b: range.1) {
                return result
            }
        }
        
        return nil
    }
    
    private static func newtonRaphson(function: (Double) -> Double, x0: Double, maxIter: Int = 100, tol: Double = 1e-8) -> Double? {
        var x = x0
        let h: Double = 1e-7
        
        for _ in 0..<maxIter {
            let fx = function(x)
            if !isValid(fx) { return nil }
            if abs(fx) < tol {
                return x
            }
            
            let fpx = (function(x + h) - function(x - h)) / (2 * h)
            if !isValid(fpx) || abs(fpx) < 1e-12 {
                return nil
            }
            
            let xNew = x - fx / fpx
            if !isValid(xNew) { return nil }
            
            if abs(xNew - x) < tol {
                return xNew
            }
            x = xNew
        }
        
        return nil
    }
    
    private static func bisection(function: (Double) -> Double, a: Double, b: Double, maxIter: Int = 200, tol: Double = 1e-10) -> Double? {
        var low = a
        var high = b
        let fa = function(low)
        let fb = function(high)
        
        guard isValid(fa), isValid(fb), fa * fb < 0 else { return nil }
        
        for _ in 0..<maxIter {
            let mid = (low + high) / 2
            let fmid = function(mid)
            
            if !isValid(fmid) {
                // mid 是奇点，调整区间
                if abs(fa) < abs(fb) {
                    high = mid
                } else {
                    low = mid
                }
                continue
            }
            
            if abs(fmid) < tol {
                return mid
            }
            
            if fa * fmid < 0 {
                high = mid
            } else {
                low = mid
            }
            
            if abs(high - low) < tol {
                return (low + high) / 2
            }
        }
        
        return nil
    }
    
    private static func solveTwoVariables(function: ([Double]) -> Double) -> [Double]? {
        // 网格搜索 + 梯度下降
        let gridSize = 20
        let range: Double = 20.0
        var bestPoint: [Double]? = nil
        var bestF: Double = Double.infinity
        
        for i in 0..<gridSize {
            for j in 0..<gridSize {
                let x = -range + 2 * range * Double(i) / Double(gridSize - 1)
                let y = -range + 2 * range * Double(j) / Double(gridSize - 1)
                let f = function([x, y])
                if isValid(f) && abs(f) < bestF {
                    bestF = abs(f)
                    bestPoint = [x, y]
                }
            }
        }
        
        guard let bp = bestPoint else { return nil }
        
        if bestF < 1e-6 {
            return bp
        }
        
        // 梯度下降
        for scale in [1.0, 0.1, 10.0, 0.01] {
            if let result = gradientDescent2D(function: function, x0: [bp[0] * scale, bp[1] * scale]) {
                return result
            }
        }
        
        return nil
    }
    
    private static func gradientDescent2D(function: ([Double]) -> Double, x0: [Double], maxIter: Int = 500, tol: Double = 1e-8) -> [Double]? {
        var x = x0
        let h: Double = 1e-6
        var learningRate: Double = 0.1
        
        for _ in 0..<maxIter {
            let fx = function(x)
            if !isValid(fx) { return nil }
            if abs(fx) < tol {
                return x
            }
            
            var xPlus = x
            xPlus[0] += h
            let fpx = function(xPlus)
            
            var yPlus = x
            yPlus[1] += h
            let fpy = function(yPlus)
            
            if !isValid(fpx) || !isValid(fpy) { return nil }
            
            let g0 = (fpx - fx) / h
            let g1 = (fpy - fx) / h
            
            let gradMag = sqrt(g0*g0 + g1*g1)
            if gradMag < 1e-10 { return nil }
            
            var xNew = x
            xNew[0] = x[0] - learningRate * g0
            xNew[1] = x[1] - learningRate * g1
            
            let fNew = function(xNew)
            if !isValid(fNew) {
                learningRate *= 0.5
                continue
            }
            
            if abs(fNew) < abs(fx) {
                learningRate *= 1.05
            } else {
                learningRate *= 0.5
                continue
            }
            
            let change = abs(xNew[0] - x[0]) + abs(xNew[1] - x[1])
            x = xNew

            if change < tol {
                return x
            }
        }
        
        if let lastX = Optional(x) {
            let f = function(lastX)
            if isValid(f) && abs(f) < 0.01 {
                return lastX
            }
        }
        return nil
    }
    
    private static func solveMultiVariable(function: ([Double]) -> Double, count: Int) -> [Double]? {
        // 多变量用梯度下降
        let initialPoints: [[Double]] = [
            Array(repeating: 0.0, count: count),
            Array(repeating: 1.0, count: count),
            Array(repeating: -1.0, count: count),
            Array(repeating: 0.5, count: count),
            Array(repeating: -0.5, count: count),
            Array(repeating: 2.0, count: count),
        ]
        
        for x0 in initialPoints {
            if let result = gradientDescentN(function: function, x0: x0) {
                return result
            }
        }
        
        return nil
    }
    
    private static func gradientDescentN(function: ([Double]) -> Double, x0: [Double], maxIter: Int = 500, tol: Double = 1e-8) -> [Double]? {
        var x = x0
        let h: Double = 1e-6
        var learningRate: Double = 0.1
        
        for _ in 0..<maxIter {
            let fx = function(x)
            if !isValid(fx) { return nil }
            if abs(fx) < tol {
                return x
            }
            
            var gradient: [Double] = []
            var allValid = true
            for i in 0..<x.count {
                var xPlus = x
                xPlus[i] += h
                let fpx = function(xPlus)
                if !isValid(fpx) { allValid = false; break }
                gradient.append((fpx - fx) / h)
            }
            if !allValid { return nil }
            
            let gradMag = sqrt(gradient.map { $0 * $0 }.reduce(0, +))
            if gradMag < 1e-10 { return nil }
            
            var xNew = x
            for i in 0..<x.count {
                xNew[i] = x[i] - learningRate * gradient[i]
            }
            
            let fNew = function(xNew)
            if !isValid(fNew) {
                learningRate *= 0.5
                continue
            }
            
            if abs(fNew) < abs(fx) {
                learningRate *= 1.05
            } else {
                learningRate *= 0.5
                continue
            }
            
            var change: Double = 0
            for i in 0..<x.count {
                change += abs(xNew[i] - x[i])
            }
            
            x = xNew
            if change < tol {
                return x
            }
        }
        
        let f = function(x)
        if isValid(f) && abs(f) < 0.01 {
            return x
        }
        return nil
    }
}
