import Foundation

class PolynomialParser {
    
    // 解析多项式字符串
    static func parse(_ expression: String) -> MultiVarPolynomial? {
        let expr = expression.replacingOccurrences(of: " ", with: "")
        guard !expr.isEmpty else { return nil }
        
        // 分割为项
        let terms = splitTerms(expr)
        
        var items: [PolyItem] = []
        for term in terms {
            guard let item = parseTerm(term) else { return nil }
            if item.coefficient.numerator != 0 {
                items.append(item)
            }
        }
        
        if items.isEmpty { return nil }
        
        return MultiVarPolynomial(items: items)
    }
    
    // 按 + 和 - 分割（保留符号）
    private static func splitTerms(_ expr: String) -> [String] {
        var terms: [String] = []
        var current = ""
        
        for (i, char) in expr.enumerated() {
            if i > 0 && (char == "+" || char == "-") {
                if !current.isEmpty {
                    terms.append(current)
                }
                current = String(char)
            } else {
                current.append(char)
            }
        }
        
        if !current.isEmpty {
            terms.append(current)
        }
        
        return terms
    }
    
    // 解析单项 "3x^2" 或 "2ab" 或 "5"
    private static func parseTerm(_ term: String) -> PolyItem? {
        if term.isEmpty { return nil }
        
        // 提取数字系数和变量部分
        var coeffStr = ""
        var varPart = term
        
        // 提取开头的数字/分数系数
        var i = 0
        if i < term.count && (term[term.index(term.startIndex, offsetBy: i)] == "+" || term[term.index(term.startIndex, offsetBy: i)] == "-") {
            coeffStr.append(term[term.index(term.startIndex, offsetBy: i)])
            i += 1
        }
        
        // 提取数字部分
        while i < term.count {
            let c = term[term.index(term.startIndex, offsetBy: i)]
            if c.isNumber || c == "/" {
                coeffStr.append(c)
                i += 1
            } else {
                break
            }
        }
        
        // 剩下的就是变量部分
        if i < term.count {
            varPart = String(term[term.index(term.startIndex, offsetBy: i)...])
        } else {
            varPart = ""
        }
        
        // 解析系数
        var coefficient: Fraction
        if coeffStr.isEmpty || coeffStr == "+" {
            coefficient = Fraction(numerator: 1, denominator: 1)
        } else if coeffStr == "-" {
            coefficient = Fraction(numerator: -1, denominator: 1)
        } else {
            if let slashIndex = coeffStr.firstIndex(of: "/") {
                let numPart = String(coeffStr[..<slashIndex])
                let denPart = String(coeffStr[coeffStr.index(after: slashIndex)...])
                guard let num = Int64(numPart), let den = Int64(denPart), den != 0 else { return nil }
                coefficient = Fraction(numerator: num, denominator: den)
            } else {
                guard let n = Int64(coeffStr) else { return nil }
                coefficient = Fraction(numerator: n, denominator: 1)
            }
        }
        
        // 解析变量部分 (e.g., "x^2", "ab", "x^2y", "a^2b^2")
        var powers: [String: Int] = [:]
        var j = 0
        while j < varPart.count {
            let c = varPart[varPart.index(varPart.startIndex, offsetBy: j)]
            if c.isLetter {
                let varName = String(c)
                j += 1
                // 检查 ^ 符号
                if j < varPart.count && varPart[varPart.index(varPart.startIndex, offsetBy: j)] == "^" {
                    j += 1
                    var powerStr = ""
                    // 支持 ^(n) 形式
                    if j < varPart.count && varPart[varPart.index(varPart.startIndex, offsetBy: j)] == "(" {
                        j += 1
                        while j < varPart.count && varPart[varPart.index(varPart.startIndex, offsetBy: j)] != ")" {
                            powerStr.append(varPart[varPart.index(varPart.startIndex, offsetBy: j)])
                            j += 1
                        }
                        if j < varPart.count && varPart[varPart.index(varPart.startIndex, offsetBy: j)] == ")" {
                            j += 1
                        }
                    } else {
                        while j < varPart.count && varPart[varPart.index(varPart.startIndex, offsetBy: j)].isNumber {
                            powerStr.append(varPart[varPart.index(varPart.startIndex, offsetBy: j)])
                            j += 1
                        }
                    }
                    if let p = Int(powerStr) {
                        powers[varName, default: 0] += p
                    }
                } else {
                    powers[varName, default: 0] += 1
                }
            } else {
                // 跳过无效字符
                j += 1
            }
        }
        
        return PolyItem(coefficient: coefficient, powers: powers)
    }
}
