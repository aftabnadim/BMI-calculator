# BMI Calculator

<img src="assets/icon.png" width="128" alt="BMI Calculator icon">

A body mass index (BMI) calculator in **US units** (feet, inches, pounds) and **metric units** (centimetres, kilograms), modelled on the calculator.net BMI calculator. Adults (20+) are classified with the WHO categories; children and teens aged 2–19 get their BMI-for-age percentile from the CDC 2000 growth charts. It is available as a native macOS app and as an installable web app for Windows, iPhone, iPad, Android and Linux. Both versions use the same formulas and pass the same 26 unit tests.

| Platform | How to get it |
|---|---|
| **macOS** 13 Ventura or later (Apple Silicon and Intel) | Download [`dist/BMI_Calculator.zip`](dist/BMI_Calculator.zip), unpack, move `BMI Calculator.app` to Applications |
| **Windows** 10/11 | Open the [web app](https://aftabnadim.github.io/BMI-calculator/) in Edge or Chrome and click **Install app** (or the install icon in the address bar) |
| **iPhone / iPad** | Open the [web app](https://aftabnadim.github.io/BMI-calculator/) in **Safari**, tap **Share** → **Add to Home Screen** → **Add** |
| **Android** | Open the [web app](https://aftabnadim.github.io/BMI-calculator/) in Chrome and tap **Install app** (or ⋮ → *Add to Home screen*) |

The installed web app opens full-screen with its own icon, remembers your last inputs and unit choice, and works offline after the first visit. To publish the web app, switch on GitHub Pages once in Settings → Pages → *Deploy from a branch* → `main` / `/docs`.

### First launch on macOS

The app is ad-hoc signed but not notarised by Apple. Right-click (or Control-click) it, choose **Open**, then **Open** again; if macOS still blocks it, use System Settings → Privacy & Security → **Open Anyway**.

## Inputs and results

Inputs: unit system (US or metric), age in years (2–120), sex, height (ft + in, or cm) and weight (lb or kg).

| Result | Adults (20+) | Children and teens (2–19) |
|---|---|---|
| BMI | weight (kg) ÷ height (m)² | same |
| Category | WHO: severe thinness < 16, moderate thinness 16–17, mild thinness 17–18.5, normal 18.5–25, overweight 25–30, obese class I 30–35, class II 35–40, class III ≥ 40 | CDC percentile: underweight < 5th, healthy weight 5th to < 85th, overweight 85th to < 95th, obesity ≥ 95th |
| Healthy BMI range | 18.5–25 kg/m² | BMI at the 5th and 85th percentile for the child's age and sex |
| Healthy weight for the height | healthy BMI range × height², in lb or kg | same, from the age-specific range |
| Weight change | amount to gain or lose to reach the healthy range | same |
| BMI Prime | BMI ÷ 25 | same |
| Ponderal Index | weight (kg) ÷ height (m)³ | same |

A coloured scale shows where the BMI falls (adults) or where the percentile falls (children).

Children's percentiles use the CDC LMS method: z = ((BMI/M)^L − 1)/(L·S), percentile = Φ(z), with L, M and S interpolated linearly by age from the official table [`data/bmiagerev.csv`](data/bmiagerev.csv) (source: https://www.cdc.gov/growthcharts/data/zscore/bmiagerev.csv). Age in months is taken as years × 12 + 0.5, following the CDC half-month convention. Categories are assigned by comparing z with the exact z-scores of the 5th, 85th and 95th percentiles.

Worked examples (also unit tests): 180 cm and 65 kg gives BMI 20.1, Normal, healthy weight 59.9–81.0 kg, BMI Prime 0.80, Ponderal Index 11.1 kg/m³ (the calculator.net example). 5 ft 10 in and 160 lb gives BMI 23.0 and healthy weight 128.9–174.2 lb. For a 10-year-old boy, a BMI equal to the CDC 85th-percentile value (19.39) returns the 85th percentile.

**BMI is a screening measure, not a diagnosis.** It does not distinguish fat from muscle and is less reliable in athletes, during pregnancy and in older adults. Decisions about weight and health should be made with a healthcare professional.

## Repository layout

| Path | Contents |
|---|---|
| `Sources/Logic.swift` | macOS: units, WHO and CDC classification, LMS percentiles, all results |
| `Sources/CDCData.swift`, `docs/cdc.js` | the CDC LMS table embedded for each platform (generated from `data/bmiagerev.csv`) |
| `Sources/App.swift` | macOS: SwiftUI interface |
| `docs/` | web app served by GitHub Pages: `index.html`, `app.js`, `logic.js` (a line-by-line port of `Logic.swift`), `style.css`, `manifest.webmanifest`, `sw.js`, `icons/` |
| `Tests/main.swift`, `Tests/logic.test.js` | the same 26 unit tests for the Swift and JavaScript logic |
| `dist/BMI_Calculator.zip` | prebuilt macOS app |
| `build.sh`, `test.sh`, `Info.plist` | macOS build and test scripts, bundle metadata |

## Building and testing

    ./test.sh                  # Swift unit tests (Xcode command-line tools)
    ./build.sh                 # builds build/BMI Calculator.app (universal, ad-hoc signed)
    node Tests/logic.test.js   # JavaScript unit tests (Node.js)

To try the web app locally, run `python3 -m http.server -d docs` and open http://localhost:8000. After changing a file in `docs/`, bump `VERSION` in `docs/sw.js` so installed copies update. When changing a formula, edit both `Sources/Logic.swift` and `docs/logic.js` and run both test suites.

The layout follows the public calculator.net BMI calculator; this is an independent implementation and is not affiliated with calculator.net.

## License

Code is released under the [MIT License](LICENSE). Copyright (c) 2026 Aftab Nadeem.

The BMI-for-age LMS reference data ([`data/bmiagerev.csv`](data/bmiagerev.csv)) are from the
[CDC 2000 Growth Charts](https://www.cdc.gov/growthcharts/) (U.S. Centers for Disease Control and Prevention),
a public-domain U.S. government work.
