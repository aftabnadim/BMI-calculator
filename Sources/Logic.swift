import Foundation

// MARK: - Units

let kgPerLb = 0.45359237
let mPerIn = 0.0254

enum Sex: String, CaseIterable { case male = "Male", female = "Female" }

/// Parses "70", "70.5", "70,5" (decimal comma). Returns nil for anything else.
func parseNum(_ s: String) -> Double? {
    var t = s.trimmingCharacters(in: .whitespaces)
    if t.filter({ $0 == "," }).count == 1 && !t.contains(".") { t = t.replacingOccurrences(of: ",", with: ".") }
    guard let v = Double(t), v.isFinite else { return nil }
    return v
}

func f1(_ v: Double) -> String { String(format: "%.1f", v) }
func f2(_ v: Double) -> String { String(format: "%.2f", v) }

// MARK: - CDC BMI-for-age reference (ages 2 to <20 years)

struct LMS { let L: Double; let M: Double; let S: Double }

/// rows[sex] = [(ageMonths, LMS)] sorted by age
let cdcRows: [Int: [(Double, LMS)]] = {
    var out: [Int: [(Double, LMS)]] = [1: [], 2: []]
    for line in cdcLMSCSV.split(separator: "\n") {
        let p = line.split(separator: ",").compactMap { Double($0) }
        guard p.count == 5 else { continue }
        out[Int(p[0]), default: []].append((p[1], LMS(L: p[2], M: p[3], S: p[4])))
    }
    for k in out.keys { out[k]!.sort { $0.0 < $1.0 } }
    return out
}()

/// Linear interpolation of L, M, S at an age in months (clamped to the table, 24–240.5).
func lms(sex: Sex, ageMonths: Double) -> LMS {
    let rows = cdcRows[sex == .male ? 1 : 2]!
    let a = min(max(ageMonths, rows.first!.0), rows.last!.0)
    var i = 0
    while i < rows.count - 2 && rows[i + 1].0 < a { i += 1 }
    let (a0, p0) = rows[i], (a1, p1) = rows[i + 1]
    let t = a1 == a0 ? 0 : (a - a0) / (a1 - a0)
    return LMS(L: p0.L + t * (p1.L - p0.L), M: p0.M + t * (p1.M - p0.M), S: p0.S + t * (p1.S - p0.S))
}

/// Standard normal CDF (Abramowitz & Stegun 7.1.26 erf; |error| < 1.5e-7, same formula as the web app).
func normCDF(_ z: Double) -> Double {
    let x = abs(z) / 2.0.squareRoot()
    let t = 1 / (1 + 0.3275911 * x)
    let y = 1 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-x * x)
    return z >= 0 ? 0.5 * (1 + y) : 0.5 * (1 - y)
}

/// Inverse of the normal CDF for the two percentiles we need is hard-coded (CDC cut-offs).
let z05 = -1.6448536269514722, z85 = 1.0364333894937898, z95 = 1.6448536269514722

func zScore(bmi: Double, _ p: LMS) -> Double {
    p.L == 0 ? log(bmi / p.M) / p.S : (pow(bmi / p.M, p.L) - 1) / (p.L * p.S)
}
func bmiAt(z: Double, _ p: LMS) -> Double {
    p.L == 0 ? p.M * exp(p.S * z) : p.M * pow(1 + p.L * p.S * z, 1 / p.L)
}

// MARK: - Categories

struct Band { let lower: Double; let name: String; let color: String }   // color as hex, shared with the web app

/// WHO adult classification (age 20+). Each band runs from `lower` up to the next band's lower bound.
let adultBands: [Band] = [
    Band(lower: 0, name: "Severe thinness", color: "#B03A2E"),
    Band(lower: 16, name: "Moderate thinness", color: "#D9822B"),
    Band(lower: 17, name: "Mild thinness", color: "#E8B23A"),
    Band(lower: 18.5, name: "Normal", color: "#2E9E5B"),
    Band(lower: 25, name: "Overweight", color: "#E8B23A"),
    Band(lower: 30, name: "Obese class I", color: "#D9822B"),
    Band(lower: 35, name: "Obese class II", color: "#C0392B"),
    Band(lower: 40, name: "Obese class III", color: "#8E1B1B"),
]

/// CDC children and teens (2 to <20 years), by BMI-for-age percentile.
let childBands: [Band] = [
    Band(lower: 0, name: "Underweight", color: "#D9822B"),
    Band(lower: 5, name: "Healthy weight", color: "#2E9E5B"),
    Band(lower: 85, name: "Overweight", color: "#E8B23A"),
    Band(lower: 95, name: "Obesity", color: "#C0392B"),
]

func band(_ value: Double, _ bands: [Band]) -> Band { bands.last { value >= $0.lower } ?? bands[0] }

// MARK: - Result

struct BMIResult {
    let bmi: Double
    let category: Band
    let isChild: Bool
    let percentile: Double?          // children only, 0–100
    let healthyBMILow: Double, healthyBMIHigh: Double
    let healthyKgLow: Double, healthyKgHigh: Double
    let prime: Double                // BMI / 25
    let ponderal: Double             // kg / m^3
    let changeKg: Double             // >0 gain, <0 lose, 0 already in range
}

/// Age in years (2–120). Under 20 uses CDC percentiles with age in months = years × 12 + 0.5 (CDC half-month convention).
func computeBMI(weightKg w: Double, heightM h: Double, ageYears: Double, sex: Sex) -> BMIResult {
    let bmi = w / (h * h)
    let isChild = ageYears < 20
    var pct: Double? = nil
    var lo = 18.5, hi = 25.0
    var cat: Band
    if isChild {
        let p = lms(sex: sex, ageMonths: ageYears * 12 + 0.5)
        let z = zScore(bmi: bmi, p)
        pct = 100 * normCDF(z)
        lo = bmiAt(z: z05, p); hi = bmiAt(z: z85, p)
        // classify on z against the exact cut-offs, so a BMI on a percentile line is never misplaced by CDF rounding
        cat = z < z05 ? childBands[0] : (z < z85 ? childBands[1] : (z < z95 ? childBands[2] : childBands[3]))
    } else {
        cat = band(bmi, adultBands)
    }
    let kgLo = lo * h * h, kgHi = hi * h * h
    let change = w < kgLo ? kgLo - w : (w > kgHi ? kgHi - w : 0)
    return BMIResult(bmi: bmi, category: cat, isChild: isChild, percentile: pct,
                     healthyBMILow: lo, healthyBMIHigh: hi, healthyKgLow: kgLo, healthyKgHigh: kgHi,
                     prime: bmi / 25, ponderal: w / (h * h * h), changeKg: change)
}

func ordinal(_ n: Int) -> String {
    let s = (n % 100 >= 11 && n % 100 <= 13) ? "th" : (["th", "st", "nd", "rd"] + Array(repeating: "th", count: 6))[n % 10]
    return "\(n)\(s)"
}
