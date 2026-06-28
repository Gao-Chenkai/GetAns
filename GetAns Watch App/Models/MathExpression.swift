import Foundation

class MathExpression {
    private let rpn: [Token]
    
    enum Token: Equatable {
        case number(Double)
        case variable(Int)
        case op(Operator)
        case fn(Function)
        
        enum Operator: String {
            case add = "+", subtract = "-", multiply = "*", divide = "/", power = "^"
        }
        
        enum Function: String {
            case sin, cos, tan, log, ln, sqrt, exp, abs
            
            func evaluate(_ x: Double) -> Double {
                switch self {
                case .sin: return Foundation.sin(x)
                case .cos: return Foundation.cos(x)
                case .tan: return Foundation.tan(x)
                case .log: return Foundation.log10(x)
                case .ln: return Foundation.log(x)
                case .sqrt: return Foundation.sqrt(x)
                case .exp: return Foundation.exp(x)
                case .abs: return Swift.abs(x)
                }
            }
        }
    }
    
    init?(expression: String, variables: [String]) {
        let parser = ExpressionParser(expression: expression, variables: variables)
        guard let rpn = parser.toRPN() else { return nil }
        self.rpn = rpn
    }
    
    func evaluate(values: [Double]) -> Double {
        var stack: [Double] = []
        for token in rpn {
            switch token {
            case .number(let n):
                stack.append(n)
            case .variable(let i):
                if i < values.count {
                    stack.append(values[i])
                } else {
                    stack.append(0)
                }
            case .op(let op):
                if stack.count >= 2 {
                    let b = stack.removeLast()
                    let a = stack.removeLast()
                    switch op {
                    case .add: stack.append(a + b)
                    case .subtract: stack.append(a - b)
                    case .multiply: stack.append(a * b)
                    case .divide: 
                        if b == 0 { stack.append(Double.nan) }
                        else { stack.append(a / b) }
                    case .power: stack.append(pow(a, b))
                    }
                }
            case .fn(let f):
                if let a = stack.last {
                    stack.removeLast()
                    stack.append(f.evaluate(a))
                }
            }
        }
        return stack.first ?? 0
    }
    
    func getRPN() -> [Token] {
        return rpn
    }
}

class ExpressionParser {
    private let tokens: [String]
    private let variables: [String]
    private let operators: [String: Int] = ["+": 1, "-": 1, "*": 2, "/": 2, "^": 3, "u-": 4]
    private let rightAssociative: Set<String> = ["^", "u-"]
    private let functions: Set<String> = ["sin", "cos", "tan", "log", "ln", "sqrt", "exp", "abs"]
    
    init(expression: String, variables: [String]) {
        self.variables = variables
        self.tokens = Self.tokenize(expression)
    }
    
    static func tokenize(_ expression: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        
        for char in expression {
            if char.isWhitespace {
                if !current.isEmpty {
                    tokens.append(current)
                    current = ""
                }
            } else if "+-*/^(),".contains(char) {
                if !current.isEmpty {
                    tokens.append(current)
                    current = ""
                }
                tokens.append(String(char))
            } else {
                current.append(char)
            }
        }
        
        if !current.isEmpty {
            tokens.append(current)
        }
        
        return tokens
    }
    
    func toRPN() -> [MathExpression.Token]? {
        var output: [MathExpression.Token] = []
        var stack: [String] = []
        
        var prevToken: String? = nil
        
        for token in tokens {
            if isNumber(token) {
                if let n = Double(token) {
                    output.append(.number(n))
                }
            } else if let varIndex = getVariableIndex(token) {
                output.append(.variable(varIndex))
            } else if functions.contains(token) {
                stack.append(token)
            } else if token == "," {
                while !stack.isEmpty && stack.last != "(" {
                    if let opStr = stack.last, let op = MathExpression.Token.Operator(rawValue: opStr) {
                        output.append(.op(op))
                    } else if let fnStr = stack.last, let fn = MathExpression.Token.Function(rawValue: fnStr) {
                        output.append(.fn(fn))
                    }
                    stack.removeLast()
                }
            } else if token == "(" {
                stack.append(token)
            } else if token == ")" {
                while !stack.isEmpty && stack.last != "(" {
                    if let last = stack.last {
                        if let op = MathExpression.Token.Operator(rawValue: last) {
                            output.append(.op(op))
                        } else if let fn = MathExpression.Token.Function(rawValue: last) {
                            output.append(.fn(fn))
                        }
                    }
                    stack.removeLast()
                }
                if !stack.isEmpty && stack.last == "(" {
                    stack.removeLast()
                }
                if !stack.isEmpty, let last = stack.last, functions.contains(last),
                   let fn = MathExpression.Token.Function(rawValue: last) {
                    output.append(.fn(fn))
                    stack.removeLast()
                }
            } else if isOperator(token) {
                var o1 = token
                if o1 == "-" && (prevToken == nil || isOperator(prevToken!) || prevToken == "(" || prevToken == ",") {
                    o1 = "u-"
                }
                
                while !stack.isEmpty && isOperator(stack.last!) {
                    let o2 = stack.last!
                    if (rightAssociative.contains(o1) && (operators[o1] ?? 0) < (operators[o2] ?? 0)) ||
                       (!rightAssociative.contains(o1) && (operators[o1] ?? 0) <= (operators[o2] ?? 0)) {
                        if let op = MathExpression.Token.Operator(rawValue: o2) {
                            output.append(.op(op))
                        }
                        stack.removeLast()
                    } else {
                        break
                    }
                }
                stack.append(o1)
            }
            prevToken = token
        }
        
        while !stack.isEmpty {
            if let last = stack.last {
                if let op = MathExpression.Token.Operator(rawValue: last) {
                    output.append(.op(op))
                } else if let fn = MathExpression.Token.Function(rawValue: last) {
                    output.append(.fn(fn))
                }
            }
            stack.removeLast()
        }
        
        return output
    }
    
    private func isNumber(_ token: String) -> Bool {
        return Double(token) != nil
    }
    
    private func isOperator(_ token: String) -> Bool {
        return ["+", "-", "*", "/", "^", "u-"].contains(token)
    }
    
    private func getVariableIndex(_ token: String) -> Int? {
        return variables.firstIndex(of: token)
    }
}
