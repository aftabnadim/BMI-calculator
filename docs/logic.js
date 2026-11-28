// BMI Calculator — calculation logic (port of Sources/Logic.swift; keep the two in sync)
(function (root) {
  const CSV = (typeof module !== "undefined" && module.exports) ? require("./cdc.js") : root.CDC_LMS_CSV;
  const kgPerLb = 0.45359237, mPerIn = 0.0254;

  function parseNum(s) {
    let t = String(s == null ? "" : s).trim();
    if ((t.match(/,/g) || []).length === 1 && !t.includes(".")) t = t.replace(",", ".");
    if (!/^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$/.test(t)) return null;
    const v = Number(t); return isFinite(v) ? v : null;
  }
  const f1 = v => v.toFixed(1), f2 = v => v.toFixed(2);

  // CDC BMI-for-age LMS rows by sex (1 male, 2 female)
  const rows = { 1: [], 2: [] };
  CSV.trim().split("\n").forEach(line => {
    const p = line.split(",").map(Number);
    if (p.length === 5 && p.every(isFinite)) rows[p[0]].push([p[1], { L: p[2], M: p[3], S: p[4] }]);
  });
  rows[1].sort((a, b) => a[0] - b[0]); rows[2].sort((a, b) => a[0] - b[0]);

  function lms(sex, ageMonths) {
    const r = rows[sex === "female" ? 2 : 1];
    const a = Math.min(Math.max(ageMonths, r[0][0]), r[r.length - 1][0]);
    let i = 0;
    while (i < r.length - 2 && r[i + 1][0] < a) i++;
    const [a0, p0] = r[i], [a1, p1] = r[i + 1];
    const t = a1 === a0 ? 0 : (a - a0) / (a1 - a0);
    return { L: p0.L + t * (p1.L - p0.L), M: p0.M + t * (p1.M - p0.M), S: p0.S + t * (p1.S - p0.S) };
  }
  function normCDF(z) {   // Abramowitz & Stegun 7.1.26, same as Swift
    const x = Math.abs(z) / Math.SQRT2, t = 1 / (1 + 0.3275911 * x);
    const y = 1 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * Math.exp(-x * x);
    return z >= 0 ? 0.5 * (1 + y) : 0.5 * (1 - y);
  }
  const z05 = -1.6448536269514722, z85 = 1.0364333894937898, z95 = 1.6448536269514722;
  const zScore = (bmi, p) => p.L === 0 ? Math.log(bmi / p.M) / p.S : (Math.pow(bmi / p.M, p.L) - 1) / (p.L * p.S);
  const bmiAt = (z, p) => p.L === 0 ? p.M * Math.exp(p.S * z) : p.M * Math.pow(1 + p.L * p.S * z, 1 / p.L);

  const adultBands = [
    { lower: 0, name: "Severe thinness", color: "#B03A2E" }, { lower: 16, name: "Moderate thinness", color: "#D9822B" },
    { lower: 17, name: "Mild thinness", color: "#E8B23A" }, { lower: 18.5, name: "Normal", color: "#2E9E5B" },
    { lower: 25, name: "Overweight", color: "#E8B23A" }, { lower: 30, name: "Obese class I", color: "#D9822B" },
    { lower: 35, name: "Obese class II", color: "#C0392B" }, { lower: 40, name: "Obese class III", color: "#8E1B1B" }];
  const childBands = [
    { lower: 0, name: "Underweight", color: "#D9822B" }, { lower: 5, name: "Healthy weight", color: "#2E9E5B" },
    { lower: 85, name: "Overweight", color: "#E8B23A" }, { lower: 95, name: "Obesity", color: "#C0392B" }];
  const band = (v, bands) => bands.filter(b => v >= b.lower).pop() || bands[0];

  function computeBMI(w, h, ageYears, sex) {
    const bmi = w / (h * h), isChild = ageYears < 20;
    let pct = null, lo = 18.5, hi = 25, cat;
    if (isChild) {
      const p = lms(sex, ageYears * 12 + 0.5), z = zScore(bmi, p);
      pct = 100 * normCDF(z); lo = bmiAt(z05, p); hi = bmiAt(z85, p);
      cat = z < z05 ? childBands[0] : z < z85 ? childBands[1] : z < z95 ? childBands[2] : childBands[3];
    } else cat = band(bmi, adultBands);
    const kgLo = lo * h * h, kgHi = hi * h * h;
    const change = w < kgLo ? kgLo - w : (w > kgHi ? kgHi - w : 0);
    return { bmi, category: cat, isChild, percentile: pct, healthyBMILow: lo, healthyBMIHigh: hi,
             healthyKgLow: kgLo, healthyKgHigh: kgHi, prime: bmi / 25, ponderal: w / (h * h * h), changeKg: change };
  }
  function ordinal(n) {
    const s = (n % 100 >= 11 && n % 100 <= 13) ? "th" : (["th", "st", "nd", "rd"][n % 10] || "th");
    return n + s;
  }
  const api = { kgPerLb, mPerIn, parseNum, f1, f2, lms, normCDF, computeBMI, ordinal, adultBands, childBands };
  if (typeof module !== "undefined" && module.exports) module.exports = api; else root.BMI = api;
})(this);
