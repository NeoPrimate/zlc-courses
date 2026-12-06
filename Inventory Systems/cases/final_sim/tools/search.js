const { sim, makeScen } = require('./endsim.js');
const opt = JSON.parse(process.argv[2] || '{}');
const train = Array.from({ length: 150 }, (_, i) => makeScen(i + 1, opt));
const test = Array.from({ length: 400 }, (_, i) => makeScen(i + 1001, opt));
const clone = o => JSON.parse(JSON.stringify(o));
const ev = (p, S) => S.map(s => sim(p, s).cash);
const mean = a => a.reduce((x, y) => x + y, 0) / a.length;
const diff = (a, b) => { const d = a.map((x, i) => x - b[i]); const m = mean(d); const sd = Math.sqrt(mean(d.map(x => (x - m) ** 2))); return { m: Math.round(m), se: Math.round(sd / Math.sqrt(d.length)) }; };

const base = { stops: [[[1422, 200], [1429, 0]], [[1412, 200], [1445, 0]], [[1420, 0]]] };
const mk = (sC, sS, sF, extra = {}) => ({ stops: [[[sC, 0]], [[sS, 0]], [[sF, 0]]], ...extra });

// coordinate descent on stop days (plain stop: full batches until day s, then 0)
function tune(extra = {}, S = train) {
  let s = [1430, 1440, 1430];
  for (let it = 0; it < 2; it++) for (let f = 0; f < 3; f++) {
    let best = null;
    for (let d = 1396; d <= 1458; d += 3) { const t = s.slice(); t[f] = d; const v = mean(ev(mk(...t, extra), S)); if (!best || v > best.v) best = { d, v }; }
    s[f] = best.d;
  }
  return s;
}
const out = { opt };
const b0 = ev(base, test); out.baseline = Math.round(mean(b0));
const sBest = tune(); out.tunedStops = sBest;
const p1 = mk(...sBest); const t1 = ev(p1, test); out.tunedVsBase = diff(t1, b0);
const res = {};
const variants = {
  mailEnd: { mail: [null, null, null] }, // filled below
  noSorToCal: { serve: { sorToCal: false } },
  sorWHserveTE: { serve: { sorToCal: true, sorWHother: true } },
  sorWHserveTE_calFirst: { serve: { sorToCal: true, sorWHother: true, calFirst: true } },
  sorWHserveCal: { serve: { sorToCal: true, sorWHcal: true } },
  addC5: { add: [5, 0, 0] }, addC10: { add: [10, 0, 0] }, addC20: { add: [20, 0, 0] },
  addS5: { add: [0, 5, 0] }, addS10: { add: [0, 10, 0] }, addS20: { add: [0, 20, 0] },
  addF2: { add: [0, 0, 2] }, addF5: { add: [0, 0, 5] }, addF10: { add: [0, 0, 10] },
};
for (const [k, ex] of Object.entries(variants)) {
  let extra = ex;
  if (k === 'mailEnd') { // mail for last batches: try mail from stop-10 days and later stops
    let best = null;
    for (const back of [6, 10, 16]) for (const shift of [0, 2, 4, 6]) {
      const s = sBest.map(x => Math.min(1458, x + shift)); const e = { mail: s.map(x => x - back) };
      const v = mean(ev(mk(...s, e), train)); if (!best || v > best.v) best = { v, s, e };
    }
    const tv = ev(mk(...best.s, best.e), test); res[k] = { stops: best.s, mailFrom: best.e.mail, vsTuned: diff(tv, t1) }; continue;
  }
  const s = tune(extra); const tv = ev(mk(...s, extra), test); res[k] = { stops: s, vsTuned: diff(tv, t1) };
}
out.variants = res;
console.log(JSON.stringify(out));
