(function () {
  const B = window.BMI, P = B.parseNum, store = window.localStorage;
  let units = store.getItem("bmi.units") || "us";
  let sex = store.getItem("bmi.sex") || "male";
  const inputs = [...document.querySelectorAll("input[data-k]")];
  const val = k => P(document.querySelector(`input[data-k="${k}"]`).value);

  inputs.forEach(el => {
    const s = store.getItem("bmi." + el.dataset.k);
    if (s !== null) el.value = s;
    el.setAttribute("inputmode", "decimal"); el.setAttribute("autocomplete", "off");
    el.addEventListener("input", () => { store.setItem("bmi." + el.dataset.k, el.value); update(); });
  });
  document.querySelectorAll("#units button").forEach(b => b.addEventListener("click", () => { units = b.dataset.u; store.setItem("bmi.units", units); update(); }));
  document.querySelectorAll("#sex button").forEach(b => b.addEventListener("click", () => { sex = b.dataset.s; store.setItem("bmi.sex", sex); update(); }));

  const esc = s => String(s).replace(/[&<>]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" }[c]));
  const row = (l, v) => `<div class="row"><span>${esc(l)}</span><b>${esc(v)}</b></div>`;

  function scale(bands, lo, hi, value, ticks, tickLabel) {
    let segs = "";
    bands.forEach((b, i) => {
      const a = Math.max(b.lower, lo), e = i + 1 < bands.length ? Math.min(bands[i + 1].lower, hi) : hi;
      if (e > a) segs += `<div class="seg-b" style="left:${100 * (a - lo) / (hi - lo)}%;width:${100 * (e - a) / (hi - lo)}%;background:${b.color}"></div>`;
    });
    const t = ticks.map(v => `<span class="tick" style="left:${100 * (v - lo) / (hi - lo)}%">${tickLabel(v)}</span>`).join("");
    const x = 100 * (Math.min(Math.max(value, lo), hi) - lo) / (hi - lo);
    return `<div class="scale"><div class="bar">${segs}<div class="marker" style="left:${x}%"></div></div><div class="ticks">${t}</div></div>`;
  }

  function update() {
    const isUS = units === "us";
    document.querySelectorAll("#units button").forEach(b => b.classList.toggle("on", b.dataset.u === units));
    document.querySelectorAll("#sex button").forEach(b => b.classList.toggle("on", b.dataset.s === sex));
    document.querySelectorAll("label.us").forEach(l => l.hidden = !isUS);
    document.querySelectorAll("label.metric").forEach(l => l.hidden = isUS);
    inputs.forEach(el => el.classList.toggle("bad", P(el.value) === null));

    const out = document.getElementById("result");
    const age = val("age");
    let w = null, h = null;
    if (isUS) { const f = val("ft"), i = val("inch"), lb = val("lb");
      if (f !== null && i !== null && lb !== null && f >= 0 && i >= 0 && lb > 0 && f * 12 + i > 0) { w = lb * B.kgPerLb; h = (f * 12 + i) * B.mPerIn; } }
    else { const c = val("cm"), k = val("kg"); if (c !== null && k !== null && c > 0 && k > 0) { w = k; h = c / 100; } }
    if (age === null || age < 2 || age > 120) { out.innerHTML = `<p class="err">Enter an age between 2 and 120 years.</p>`; return; }
    if (w === null) { out.innerHTML = `<p class="err">Enter a positive height and weight.</p>`; return; }

    const r = B.computeBMI(w, h, age, sex);
    const wt = kg => isUS ? B.f1(kg / B.kgPerLb) + " lb" : B.f1(kg) + " kg";
    const change = r.changeKg > 0 ? `Gain ${wt(r.changeKg)} to reach the healthy range`
                 : r.changeKg < 0 ? `Lose ${wt(-r.changeKg)} to reach the healthy range` : "Within the healthy range";
    let h2 = `<h2>Result</h2><div class="bmi">BMI = ${B.f1(r.bmi)} kg/m² <span style="color:${r.category.color}">(${esc(r.category.name)})</span></div>`;
    h2 += r.isChild
      ? scale(B.childBands, 0, 100, r.percentile, [5, 85, 95], v => v + "th")
      : scale(B.adultBands, 12, 42, r.bmi, [16, 17, 18.5, 25, 30, 35, 40], v => String(v));
    h2 += "<hr>";
    if (r.isChild) {
      const ageTxt = Number.isInteger(age) ? String(age) : B.f1(age);
      h2 += row("BMI-for-age percentile (CDC)", B.ordinal(Math.floor(r.percentile)) + " percentile");
      h2 += row(`Healthy BMI range for age ${ageTxt}`, `${B.f1(r.healthyBMILow)} – ${B.f1(r.healthyBMIHigh)} kg/m²`);
    } else h2 += row("Healthy BMI range", "18.5 – 25 kg/m²");
    h2 += row("Healthy weight for the height", `${wt(r.healthyKgLow)} – ${wt(r.healthyKgHigh)}`);
    h2 += row("Weight change", change);
    h2 += row("BMI Prime", B.f2(r.prime));
    h2 += row("Ponderal Index", B.f1(r.ponderal) + " kg/m³");
    h2 += `<p class="hint">${r.isChild
      ? "Ages 2–19: category from the CDC 2000 BMI-for-age growth charts (underweight &lt; 5th, healthy 5th to &lt; 85th, overweight 85th to &lt; 95th, obesity ≥ 95th percentile)."
      : "Ages 20+: WHO adult classification. BMI Prime = BMI ÷ 25; Ponderal Index = weight ÷ height³."}</p>`;
    out.innerHTML = h2;
  }
  update();

  let deferred = null;
  window.addEventListener("beforeinstallprompt", e => { e.preventDefault(); deferred = e; document.getElementById("installBtn").hidden = false; });
  document.getElementById("installBtn").addEventListener("click", async () => {
    if (!deferred) return;
    deferred.prompt(); await deferred.userChoice; deferred = null;
    document.getElementById("installBtn").hidden = true;
  });
  if ("serviceWorker" in navigator) navigator.serviceWorker.register("sw.js");
})();
