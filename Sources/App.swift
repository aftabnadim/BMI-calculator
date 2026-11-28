import SwiftUI
import AppKit

@main
struct BMICalculatorApp: App {
    var body: some Scene {
        WindowGroup("BMI Calculator") {
            ContentView().frame(minWidth: 820, idealWidth: 880, minHeight: 600, idealHeight: 640)
        }
        .windowResizability(.contentMinSize)
    }
}

extension Color {
    init(hex: String) {
        var v: UInt64 = 0
        Scanner(string: hex.replacingOccurrences(of: "#", with: "")).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

struct ContentView: View {
    @AppStorage("units") var units = "us"          // "us" or "metric"
    @AppStorage("age") var age = "25"
    @AppStorage("sex") var sex = Sex.male.rawValue
    @AppStorage("ft") var ft = "5"
    @AppStorage("inch") var inch = "10"
    @AppStorage("lb") var lb = "160"
    @AppStorage("cm") var cm = "180"
    @AppStorage("kg") var kg = "65"

    var isUS: Bool { units == "us" }

    /// (weight kg, height m) or nil if inputs are invalid
    var inputs: (Double, Double)? {
        if isUS {
            guard let f = parseNum(ft), let i = parseNum(inch), let w = parseNum(lb), f >= 0, i >= 0, w > 0, f * 12 + i > 0 else { return nil }
            return (w * kgPerLb, (f * 12 + i) * mPerIn)
        }
        guard let c = parseNum(cm), let w = parseNum(kg), c > 0, w > 0 else { return nil }
        return (w, c / 100)
    }
    var ageValue: Double? { guard let a = parseNum(age), a >= 2, a <= 120 else { return nil }; return a }

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            inputPanel.frame(width: 330)
            resultPanel.frame(maxWidth: .infinity)
        }
        .padding(20)
    }

    // MARK: inputs
    var inputPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("BMI Calculator").font(.largeTitle.weight(.semibold))
            Picker("", selection: $units) {
                Text("US units").tag("us"); Text("Metric units").tag("metric")
            }
            .pickerStyle(.segmented).labelsHidden()
            Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 12) {
                GridRow {
                    Text("Age")
                    HStack { field($age, width: 70); Text("years (2–120)").foregroundStyle(.secondary) }
                }
                GridRow {
                    Text("Sex")
                    Picker("", selection: $sex) { ForEach(Sex.allCases, id: \.rawValue) { Text($0.rawValue).tag($0.rawValue) } }
                        .pickerStyle(.segmented).labelsHidden().frame(width: 180)
                }
                GridRow {
                    Text("Height")
                    if isUS {
                        HStack { field($ft, width: 50); Text("ft"); field($inch, width: 50); Text("in") }
                    } else {
                        HStack { field($cm, width: 80); Text("cm") }
                    }
                }
                GridRow {
                    Text("Weight")
                    if isUS { HStack { field($lb, width: 80); Text("lb") } } else { HStack { field($kg, width: 80); Text("kg") } }
                }
            }
            Spacer()
            Text("BMI is a screening measure, not a diagnosis. It does not distinguish fat from muscle and is less reliable in athletes, pregnancy and older adults. Discuss your weight and health with a healthcare professional.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    func field(_ text: Binding<String>, width: CGFloat) -> some View {
        TextField("", text: text)
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .frame(width: width)
            .foregroundColor(parseNum(text.wrappedValue) == nil ? .red : .primary)
    }

    // MARK: results
    @ViewBuilder var resultPanel: some View {
        if let (w, h) = inputs, let a = ageValue {
            let s: Sex = sex == Sex.female.rawValue ? .female : .male
            let r = computeBMI(weightKg: w, heightM: h, ageYears: a, sex: s)
            ResultView(r: r, isUS: isUS, ageYears: a)
        } else {
            VStack {
                Text(ageValue == nil ? "Enter an age between 2 and 120 years." : "Enter a positive height and weight.")
                    .foregroundColor(.red)
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
        }
    }
}

struct ResultView: View {
    let r: BMIResult
    let isUS: Bool
    let ageYears: Double

    func weight(_ kg: Double) -> String { isUS ? f1(kg / kgPerLb) + " lb" : f1(kg) + " kg" }

    var changeText: String {
        if r.changeKg > 0 { return "Gain " + weight(r.changeKg) + " to reach the healthy range" }
        if r.changeKg < 0 { return "Lose " + weight(-r.changeKg) + " to reach the healthy range" }
        return "Within the healthy range"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Result").font(.headline).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("BMI = \(f1(r.bmi)) kg/m²").font(.system(size: 30, weight: .bold)).monospacedDigit()
                Text("(\(r.category.name))").font(.title2.weight(.semibold)).foregroundColor(Color(hex: r.category.color))
            }
            .textSelection(.enabled)
            if r.isChild { PercentileScale(pct: r.percentile ?? 0) } else { AdultScale(bmi: r.bmi) }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                if r.isChild, let p = r.percentile {
                    row("BMI-for-age percentile (CDC)", ordinal(Int(p.rounded(.down))) + " percentile")
                    row("Healthy BMI range for age \(fmtAge)", "\(f1(r.healthyBMILow)) – \(f1(r.healthyBMIHigh)) kg/m²")
                } else {
                    row("Healthy BMI range", "18.5 – 25 kg/m²")
                }
                row("Healthy weight for the height", weight(r.healthyKgLow) + " – " + weight(r.healthyKgHigh))
                row("Weight change", changeText)
                row("BMI Prime", f2(r.prime))
                row("Ponderal Index", f1(r.ponderal) + " kg/m³")
            }
            Text(r.isChild
                 ? "Ages 2–19: category from the CDC 2000 BMI-for-age growth charts (underweight < 5th, healthy 5th to < 85th, overweight 85th to < 95th, obesity ≥ 95th percentile)."
                 : "Ages 20+: WHO adult classification. BMI Prime = BMI ÷ 25; Ponderal Index = weight ÷ height³.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.2)))
    }

    var fmtAge: String { ageYears == ageYears.rounded() ? String(Int(ageYears)) : f1(ageYears) }

    func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit().textSelection(.enabled)
        }
    }
}

/// Coloured adult BMI bands from 12 to 42 with a marker at the user's BMI.
struct AdultScale: View {
    let bmi: Double
    let lo = 12.0, hi = 42.0
    var body: some View {
        GeometryReader { g in
            let W = g.size.width
            ZStack(alignment: .topLeading) {
                ForEach(0..<adultBands.count, id: \.self) { i in
                    let a = max(adultBands[i].lower, lo)
                    let b = i + 1 < adultBands.count ? min(adultBands[i + 1].lower, hi) : hi
                    if b > a {
                        Rectangle().fill(Color(hex: adultBands[i].color))
                            .frame(width: W * (b - a) / (hi - lo), height: 16)
                            .offset(x: W * (a - lo) / (hi - lo), y: 0)
                    }
                }
                ForEach([16.0, 17, 18.5, 25, 30, 35, 40], id: \.self) { v in
                    Text(v == 18.5 ? "18.5" : String(Int(v))).font(.caption2).foregroundStyle(.secondary)
                        .position(x: W * (v - lo) / (hi - lo), y: 28)
                }
                marker(x: W * (min(max(bmi, lo), hi) - lo) / (hi - lo))
            }
        }
        .frame(height: 38)
    }
}

/// Percentile bar 0–100 with CDC bands for children.
struct PercentileScale: View {
    let pct: Double
    var body: some View {
        GeometryReader { g in
            let W = g.size.width
            ZStack(alignment: .topLeading) {
                ForEach(0..<childBands.count, id: \.self) { i in
                    let a = childBands[i].lower
                    let b = i + 1 < childBands.count ? childBands[i + 1].lower : 100
                    Rectangle().fill(Color(hex: childBands[i].color))
                        .frame(width: W * (b - a) / 100, height: 16).offset(x: W * a / 100, y: 0)
                }
                ForEach([5.0, 85, 95], id: \.self) { v in
                    Text("\(Int(v))th").font(.caption2).foregroundStyle(.secondary).position(x: W * v / 100, y: 28)
                }
                marker(x: W * min(max(pct, 0), 100) / 100)
            }
        }
        .frame(height: 38)
    }
}

func marker(x: CGFloat) -> some View {
    Rectangle().fill(Color.primary).frame(width: 3, height: 24).cornerRadius(1.5).offset(x: x - 1.5, y: -4)
}
