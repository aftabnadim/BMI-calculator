// Same checks as Tests/main.swift, run against docs/logic.js:  node Tests/logic.test.js
const B = require("../docs/logic.js");
let fails = 0, n = 0;
function near(name, a, b, tol) { n++; const ok = Math.abs(a - b) <= tol; if (!ok) fails++; console.log(ok ? "PASS" : "FAIL", name, a, "expected", b, "±", tol); }
function eq(name, a, b) { n++; const ok = a === b; if (!ok) fails++; console.log(ok ? "PASS" : "FAIL", name, JSON.stringify(a), "expected", JSON.stringify(b)); }
let r = B.computeBMI(65, 1.80, 25, "male");
eq("adult BMI", B.f1(r.bmi), "20.1"); eq("adult category", r.category.name, "Normal");
eq("healthy kg low", B.f1(r.healthyKgLow), "59.9"); eq("healthy kg high", B.f1(r.healthyKgHigh), "81.0");
eq("BMI prime", B.f2(r.prime), "0.80"); eq("ponderal", B.f1(r.ponderal), "11.1"); near("no change", r.changeKg, 0, 1e-12);
const h = (5 * 12 + 10) * B.mPerIn, w = 160 * B.kgPerLb;
r = B.computeBMI(w, h, 30, "female");
eq("US BMI", B.f1(r.bmi), "23.0"); eq("US healthy lb low", B.f1(r.healthyKgLow / B.kgPerLb), "128.9"); eq("US healthy lb high", B.f1(r.healthyKgHigh / B.kgPerLb), "174.2");
eq("18.5 is Normal", B.computeBMI(18.5, 1, 40, "male").category.name, "Normal");
eq("25 is Overweight", B.computeBMI(25, 1, 40, "male").category.name, "Overweight");
eq("15.9 severe", B.computeBMI(15.9, 1, 40, "male").category.name, "Severe thinness");
eq("40 class III", B.computeBMI(40, 1, 40, "male").category.name, "Obese class III");
near("lose to BMI 25", B.computeBMI(90, 1.80, 40, "male").changeKg, 81 - 90, 1e-9);
r = B.computeBMI(19.3904113, 1, 10, "male");
near("boy 10y P85", r.percentile, 85, 0.01); eq("boy 10y P85 category", r.category.name, "Overweight");
near("boy 10y healthy high = P85", r.healthyBMIHigh, 19.3904113, 0.001); near("boy 10y healthy low = P5", r.healthyBMILow, 14.21865508, 0.001);
near("boy 10y P95", B.computeBMI(22.15409238, 1, 10, "male").percentile, 95, 0.01);
near("girl 5y P5", B.computeBMI(13.52091027, 1, 5, "female").percentile, 5, 0.01);
r = B.computeBMI(15.15188405, 1, 5, "female"); near("girl 5y median", r.percentile, 50, 0.01); eq("girl 5y healthy", r.category.name, "Healthy weight");
const a = B.lms("male", 121.0); n++; if (a.M > 16.6 && a.M < 16.8) console.log("PASS interp M", a.M); else { fails++; console.log("FAIL interp M", a.M); }
eq("age 20 uses adult", B.computeBMI(65, 1.8, 20, "male").isChild ? "child" : "adult", "adult");
eq("ordinal", [1, 2, 3, 11, 22, 85].map(B.ordinal).join(""), "1st2nd3rd11th22nd85th");
console.log(`${n - fails}/${n} passed`);
process.exit(fails ? 1 : 0);
