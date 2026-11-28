import Foundation
var fails = 0, n = 0
func near(_ name: String, _ a: Double, _ b: Double, _ tol: Double) {
    n += 1; let ok = abs(a - b) <= tol; if !ok { fails += 1 }; print(ok ? "PASS" : "FAIL", name, a, "expected", b, "±", tol)
}
func eq(_ name: String, _ a: String, _ b: String) { n += 1; let ok = a == b; if !ok { fails += 1 }; print(ok ? "PASS" : "FAIL", name, a, "expected", b) }

// calculator.net worked example: 25-year-old male, 180 cm, 65 kg
var r = computeBMI(weightKg: 65, heightM: 1.80, ageYears: 25, sex: .male)
eq("adult BMI", f1(r.bmi), "20.1"); eq("adult category", r.category.name, "Normal")
eq("healthy kg low", f1(r.healthyKgLow), "59.9"); eq("healthy kg high", f1(r.healthyKgHigh), "81.0")
eq("BMI prime", f2(r.prime), "0.80"); eq("ponderal", f1(r.ponderal), "11.1"); near("no change", r.changeKg, 0, 1e-12)
// US example: 5 ft 10 in, 160 lb
let h = (5 * 12 + 10) * mPerIn, w = 160 * kgPerLb
r = computeBMI(weightKg: w, heightM: h, ageYears: 30, sex: .female)
eq("US BMI", f1(r.bmi), "23.0"); eq("US healthy lb low", f1(r.healthyKgLow / kgPerLb), "128.9"); eq("US healthy lb high", f1(r.healthyKgHigh / kgPerLb), "174.2")
// category boundaries
eq("18.5 is Normal", computeBMI(weightKg: 18.5, heightM: 1, ageYears: 40, sex: .male).category.name, "Normal")
eq("25 is Overweight", computeBMI(weightKg: 25, heightM: 1, ageYears: 40, sex: .male).category.name, "Overweight")
eq("15.9 severe", computeBMI(weightKg: 15.9, heightM: 1, ageYears: 40, sex: .male).category.name, "Severe thinness")
eq("40 class III", computeBMI(weightKg: 40, heightM: 1, ageYears: 40, sex: .male).category.name, "Obese class III")
r = computeBMI(weightKg: 90, heightM: 1.80, ageYears: 40, sex: .male)
near("lose to BMI 25", r.changeKg, 81 - 90, 1e-9)
// CDC: BMI equal to the published P85 / P5 / P95 at a table age must give that percentile
// boy 120.5 months (age 10.0 y → 10×12+0.5), P85 = 19.3904113, P95 = 22.15409238
r = computeBMI(weightKg: 19.3904113, heightM: 1, ageYears: 10, sex: .male)
near("boy 10y P85", r.percentile!, 85, 0.01); eq("boy 10y P85 category", r.category.name, "Overweight")
near("boy 10y healthy high = P85", r.healthyBMIHigh, 19.3904113, 0.001); near("boy 10y healthy low = P5", r.healthyBMILow, 14.21865508, 0.001)
r = computeBMI(weightKg: 22.15409238, heightM: 1, ageYears: 10, sex: .male); near("boy 10y P95", r.percentile!, 95, 0.01)
// girl 60.5 months (age 5.0 y), P5 = 13.52091027, median 15.15188405
r = computeBMI(weightKg: 13.52091027, heightM: 1, ageYears: 5, sex: .female); near("girl 5y P5", r.percentile!, 5, 0.01)
r = computeBMI(weightKg: 15.15188405, heightM: 1, ageYears: 5, sex: .female); near("girl 5y median", r.percentile!, 50, 0.01); eq("girl 5y healthy", r.category.name, "Healthy weight")
// interpolation between half-month rows stays monotone and finite
let a = lms(sex: .male, ageMonths: 121.0); n += 1
if a.M > 16.6 && a.M < 16.8 { print("PASS interp M", a.M) } else { fails += 1; print("FAIL interp M", a.M) }
eq("age 20 uses adult", computeBMI(weightKg: 65, heightM: 1.8, ageYears: 20, sex: .male).isChild ? "child" : "adult", "adult")
eq("ordinal", ordinal(1) + ordinal(2) + ordinal(3) + ordinal(11) + ordinal(22) + ordinal(85), "1st2nd3rd11th22nd85th")
print("\(n - fails)/\(n) passed")
exit(fails == 0 ? 0 : 1)
