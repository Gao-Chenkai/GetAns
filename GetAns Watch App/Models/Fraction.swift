import Foundation

struct Fraction: Equatable {
    let numerator: Int64
    let denominator: Int64
    
    init(numerator: Int64, denominator: Int64) {
        let g = Self.gcd(abs(numerator), abs(denominator))
        var n = numerator / g
        var d = denominator / g
        if d < 0 {
            n = -n
            d = -d
        }
        self.numerator = n
        self.denominator = d
    }
    
    static func gcd(_ a: Int64, _ b: Int64) -> Int64 {
        var a = a
        var b = b
        while b != 0 {
            let t = b
            b = a % b
            a = t
        }
        return a
    }
    
    static func fromDouble(_ value: Double, maxDenominator: Int64 = 10000) -> Fraction {
        if value.isNaN || value.isInfinite {
            return Fraction(numerator: 0, denominator: 1)
        }
        
        if abs(value) > 1e15 {
            return Fraction(numerator: Int64(value), denominator: 1)
        }
        
        let sign: Int64 = value < 0 ? -1 : 1
        var x = abs(value)
        var a: Int64 = Int64(x)
        var h1: Int64 = 1, h: Int64 = a
        var k1: Int64 = 0, k: Int64 = 1
        
        for _ in 0..<50 {
            let frac = x - Double(a)
            if frac < 1e-12 {
                break
            }
            x = 1.0 / frac
            a = Int64(x)
            
            let h2 = a * h + h1
            let k2 = a * k + k1
            
            if h2 > maxDenominator || k2 > maxDenominator {
                break
            }
            
            h1 = h
            h = h2
            k1 = k
            k = k2
        }
        
        if k == 0 {
            return Fraction(numerator: sign * h, denominator: 1)
        }
        return Fraction(numerator: sign * h, denominator: k)
    }
    
    var display: String {
        if denominator == 1 {
            return "\(numerator)"
        }
        return "\(numerator)/\(denominator)"
    }
    
    var doubleValue: Double {
        return Double(numerator) / Double(denominator)
    }
    
    // 运算符重载
    static func + (a: Fraction, b: Fraction) -> Fraction {
        return Fraction(numerator: a.numerator * b.denominator + b.numerator * a.denominator, denominator: a.denominator * b.denominator)
    }
    
    static func - (a: Fraction, b: Fraction) -> Fraction {
        return Fraction(numerator: a.numerator * b.denominator - b.numerator * a.denominator, denominator: a.denominator * b.denominator)
    }
    
    static func * (a: Fraction, b: Fraction) -> Fraction {
        return Fraction(numerator: a.numerator * b.numerator, denominator: a.denominator * b.denominator)
    }
    
    static func / (a: Fraction, b: Fraction) -> Fraction {
        if b.numerator == 0 {
            return Fraction(numerator: 0, denominator: 1)
        }
        return Fraction(numerator: a.numerator * b.denominator, denominator: a.denominator * b.numerator)
    }
    
    static prefix func - (a: Fraction) -> Fraction {
        return Fraction(numerator: -a.numerator, denominator: a.denominator)
    }
    
    static func * (a: Fraction, b: Int64) -> Fraction {
        return Fraction(numerator: a.numerator * b, denominator: a.denominator)
    }
    
    static func * (a: Int64, b: Fraction) -> Fraction {
        return Fraction(numerator: a * b.numerator, denominator: b.denominator)
    }
}
