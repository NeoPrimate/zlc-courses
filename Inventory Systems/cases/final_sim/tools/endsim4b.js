// Independent endgame simulation from the day-1165 position (leanmachine, 3-day SCG).
const fs = require('fs');
const dem = JSON.parse(fs.readFileSync(__dirname + '/nd9/dem.json')).slice(1).map(r => r.map(Number)); // day, Cal, Sor, Tyr, Ent, Far (to 1174)
const D = {}; for (const r of dem) D[r[0]] = r.slice(1);
const LASTOBS = dem[dem.length - 1][0];
const END = 1460, DECL = 1430, START = 1421;
const eol = t => t < DECL ? 1 : Math.max(0, (END - t) / (END - DECL));

// ---------- RNG ----------
function rng(seed) { let s = seed >>> 0 || 1; return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; }
function pois(R, m) { if (m <= 0) return 0; if (m > 40) { let u = R(), v = R(); return Math.max(0, Math.round(m + Math.sqrt(m) * Math.sqrt(-2 * Math.log(u + 1e-12)) * Math.cos(2 * Math.PI * v))); } let L = Math.exp(-m), k = 0, p = 1; do { k++; p *= R(); } while (p > L); return k - 1; }
function norm(R) { return Math.sqrt(-2 * Math.log(R() + 1e-12)) * Math.cos(2 * Math.PI * R()); }

// ---------- demand calibration ----------
const mean = (a, b, c) => { let s = 0, n = 0; for (let t = a; t <= b; t++) if (D[t]) { s += D[t][c]; n++; } return s / n; };
const smooth = (t) => { let s = 0, n = 0; for (let k = -7; k <= 7; k++) if (D[t + k]) { s += D[t + k][0]; n++; } return n ? s / n : 0; };
// Calopeia: past-year shapes, each scaled to this year's level over 1055-1174
const years = [365, 730, 1095].filter(o => 1055 - o >= 8);
const curLvl = mean(1055, LASTOBS, 0);
const shapes = years.map(o => { const base = mean(1055 - o, LASTOBS - o, 0); const k = curLvl / base; const f = []; for (let t = START; t <= END; t++) f[t] = smooth(t - o) * k; return { o, k, f }; });
// Sorange linear fit 1000-LASTOBS
let sx = 0, sy = 0, sxx = 0, sxy = 0, n = 0; for (let t = 1000; t <= LASTOBS; t++) { const y = D[t][1]; sx += t; sy += y; sxx += t * t; sxy += t * y; n++; }
const sSl = (n * sxy - sx * sy) / (n * sxx - sx * sx), sInt = (sy - sSl * sx) / n;
const tyr = mean(1000, LASTOBS, 2), ent = mean(900, LASTOBS, 3), far = mean(1000, LASTOBS, 4);
const CAL = { shapes: shapes.map(s => ({ o: s.o, k: +s.k.toFixed(2) })), sorSlope: +sSl.toFixed(3), sor1174: +(sInt + sSl * 1174).toFixed(1), tyr: +tyr.toFixed(1), ent: +ent.toFixed(1), far: +far.toFixed(1) };

function makeScen(seed, opt = {}) {
  const R = rng(seed * 7919 + 13);
  const sh = shapes[Math.floor(R() * shapes.length)];
  const cScale = 1 + 0.08 * norm(R);
  const slope = (opt.slope ?? sSl) + 0.024 * norm(R) * (opt.slope != null ? 0 : 1);
  const tyrM = tyr * (0.8 + 0.4 * R()), entM = opt.ent ?? (4 + 14 * R()), farM = (opt.farM ?? far) * (0.85 + 0.3 * R());
  const out = {};
  for (let t = START; t <= END; t++) {
    if (t <= LASTOBS && !opt.noObs) { out[t] = D[t].slice(); continue; }
    const e = eol(t), mult = opt.mult ?? 1;
    const sorM = opt.sorLvl != null ? opt.sorLvl * (1 + 0.06 * 0) : Math.max(0, sInt + sSl * LASTOBS + slope * (Math.min(t, DECL) - LASTOBS));
    const ents = (() => { let k = 0; const p = entM / 250 * e * mult; let q = 0; while (R() < p && k < 3) { q += 250; k++; } return q; })();
    out[t] = [pois(R, sh.f[t] * cScale * e * mult), pois(R, sorM * e * mult), pois(R, tyrM * e * mult), ents, pois(R, farM * e * mult)];
  }
  return { d: out, seed };
}

// ---------- simulation ----------
// factories: 0 Cal, 1 Sor, 2 Far. warehouses: 0 Cal, 1 Sor, 2 Far.
function sim(pol, scen, rec) {
  const R = rng(scen.seed * 31 + 7); // order interleaving, common across policies
  let cash = 23057000;
  const wh = [100, 0, 183];
  const ships = [[1422.47, 0, 400], [1427.23, 0, 400], [1423.703, 1, 400], [1427.176, 2, 200]]; // [arrive, wh, q]
  const caps = [84.05, 61.02, 15];
  const capAddDay = pol.capDay ?? 1265;
  const add = pol.add || [0, 0, 0];
  cash -= (add[0] + add[1] + add[2]) * 50000;
  // current batch in production
  const fac = [{ start: 1420.231, q: 400 }, { start: 1416.703, q: 400 }, { start: 1420.176, q: 200 }].map((b, f) => ({ ...b, fin: null, f }));
  const capAt = (f, t) => caps[f] + (t >= capAddDay ? add[f] : 0);
  const finish = (f, start, q) => { // integrate capacity
    let t = start, left = q;
    while (true) { const r = capAt(f, t); const nb = t < capAddDay ? capAddDay : Infinity; const can = (nb - t) * r; if (can >= left) return t + left / r; left -= can; t = nb; }
  };
  for (const b of fac) b.fin = finish(b.f, b.start, b.q);
  const qFor = (f, t) => { const s = pol.stops[f]; // s: [[day, q], ...] sorted, base q
    let q = [400, 400, 200][f]; for (const [d, qq] of s) if (t >= d) q = qq; return q; };
  const mailFor = (f, t) => pol.mail && pol.mail[f] != null && t >= pol.mail[f];
  const serve = pol.serve || { sorToCal: true, sorWHother: false };
  const lost = [0, 0, 0, 0, 0]; let sold = 0;
  const hD = 100 / 365, iD = 0.10 / 365;
  for (let d = START; d <= END; d++) {
    // production events up to end of day d
    for (const b of fac) {
      while (b && b.fin != null && b.fin < d + 1) {
        const t = b.fin, mail = b.mail;
        const tr = mail ? 1 : 7;
        if (b.q > 0) {
          ships.push([t + tr, b.f, b.q]);
          cash -= mail ? 150 * b.q : 15000 * Math.ceil(b.q / 200);
        }
        const q = qFor(b.f, t);
        if (q > 0 && t < END) { b.start = t; b.q = q; b.mail = mailFor(b.f, t); b.fin = finish(b.f, t, q); cash -= 1500 + 1000 * q; if (rec) rec.batches.push([b.f, +t.toFixed(2), q, b.mail ? 'mail' : 'truck']); }
        else { b.q = 0; b.mail = false; let nd = null; for (const [dd, qq] of pol.stops[b.f]) if (dd > t && qq > 0) { nd = dd; break; } b.fin = nd; }
      }
    }
    // arrivals during day d
    for (let i = ships.length - 1; i >= 0; i--) if (ships[i][0] < d + 1) { wh[ships[i][1]] += ships[i][2]; ships.splice(i, 1); }
    // demand
    const dd = scen.d[d]; const orders = [];
    for (let r = 0; r < 5; r++) {
      let q = dd[r]; if (r === 3) { for (let k = 0; k < q / 250; k++) orders.push([r, 250]); continue; }
      while (q > 0) { const s = Math.min(q, 3 + Math.floor(R() * 10)); orders.push([r, s]); q -= s; }
    }
    for (let i = orders.length - 1; i > 0; i--) { const j = Math.floor(R() * (i + 1)); [orders[i], orders[j]] = [orders[j], orders[i]]; }
    for (const [r, q] of orders) {
      let pref;
      if (r === 0) pref = serve.sorWHcal ? [0, 1] : [0];
      else if (r === 1) pref = serve.sorToCal ? [1, 0] : [1];
      else if ((r === 2 || r === 3) && pol.noTE && d >= pol.noTE[0] && d < pol.noTE[1]) pref = [];
      else if (r === 1 && pol.noSC && d >= pol.noSC[0] && d < pol.noSC[1]) pref = [1];
      else if (r === 2 || r === 3) pref = serve.sorWHother ? (serve.calFirst ? [0, 1] : [1, 0]) : (serve.noCalTE ? [] : [0]);
      else pref = [2];
      if (pol.farMain && d >= pol.farMain[0] && d < pol.farMain[1] && r !== 4) pref = (pol.farFirst && pol.farFirst.includes(r)) ? [2].concat(pref) : pref.concat([2]);
      let w = pref.find(x => wh[x] >= q); let got = q;
      if (w == null) { w = pref.find(x => wh[x] > 0); got = w == null ? 0 : Math.min(q, wh[w]); }
      if (got > 0) { wh[w] -= got; sold += got; const fu = (w === 0 && r === 0) || (w === 1 && r === 1) || (w === 2 && r === 4) ? 150 : (w === 2 ? 400 : 200); cash += got * (1450 - fu); }
      lost[r] += q - got;
    }
    cash -= (wh[0] + wh[1] + wh[2]) * hD;
    cash += Math.max(0, cash) * iD;
    if (rec) { rec.wh.push([d, ...wh.map(Math.round)]); (rec.cash = rec.cash || []).push(cash); }
  }
  return { cash, lost, sold, left: wh.reduce((a, b) => a + b, 0) + ships.reduce((a, s) => a + s[2], 0) };
}
module.exports = { sim, makeScen, CAL, D, LASTOBS };
