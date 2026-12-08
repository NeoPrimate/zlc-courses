// Run the team's browser planner (data/scg_planner_3day.v4.html) headless, as on day 730.
//
//   node analysis/planner_run.mjs <planner.html> <out.json>
//
// The planner's own script runs unchanged inside a stub page. Two edits only:
// - the saved day-796 restart position is not applied (the page's defaults are the day-730 position);
// - the page is not drawn (renderAll is a no-op), and the button wiring at the end is skipped.
// Its seeds are fixed, so the output is deterministic.

import fs from "node:fs";
import vm from "node:vm";

const [src, out] = process.argv.slice(2);
const html = fs.readFileSync(src, "utf8");
let code = html.slice(html.indexOf("<script>") + 8, html.lastIndexOf("</script>"));

const CUT = "for(const [id,value] of Object.entries(restartInputs))el(id).value=value;";
if (!code.includes(CUT)) throw Error("planner changed: restart block not found");
code = code.slice(0, code.indexOf(CUT));  // keeps buildForm() and the restartInputs literal, drops the init

// ---------- stub page ----------
const reg = new Map();
class El {
  constructor(id) { this.id = id; this.value = ""; this.checked = false; this.style = {}; this.dataset = {};
    this.textContent = ""; this.disabled = false; this.clientWidth = 700; this.clientHeight = 260; this._html = "";
    this.classList = { add() {}, remove() {}, toggle() {}, contains() { return false; } }; }
  get innerHTML() { return this._html; }
  set innerHTML(h) { this._html = String(h); parseControls(this._html); }
  get firstElementChild() { return this._c || (this._c = new El()); }
  querySelectorAll() { return []; }
  insertAdjacentHTML() {}
  addEventListener() {}
  getContext() { return null; }
}
const attr = (s, a) => { const m = new RegExp(`\\b${a}="([^"]*)"`).exec(s); return m ? m[1] : null; };
function parseControls(h) {
  const re = /<(input|select|textarea)\b([^>]*)>/g; let m;
  while ((m = re.exec(h))) {
    const id = attr(m[2], "id"); if (!id) continue;
    const e = new El(id);
    if (m[1] === "input") { e.value = attr(m[2], "value") ?? ""; e.checked = /\bchecked\b/.test(m[2]); }
    else if (m[1] === "select") {
      const body = h.slice(re.lastIndex, h.indexOf("</select>", re.lastIndex));
      const opts = [...body.matchAll(/<option value="([^"]*)"([^>]*)>/g)];
      const sel = opts.find(o => /\bselected\b/.test(o[2])) || opts[0];
      e.value = sel ? sel[1] : "";
    } else e.value = h.slice(re.lastIndex, h.indexOf("</textarea>", re.lastIndex));
    reg.set(id, e);
  }
}
// static controls of the page body (outside the script)
parseControls(html.slice(0, html.indexOf("<script>")));
const document = {
  getElementById: id => { if (!reg.has(id)) reg.set(id, new El(id)); return reg.get(id); },
  querySelectorAll: () => [],
};
const ctx = vm.createContext({
  document, window: { addEventListener() {}, scrollTo() {}, devicePixelRatio: 1 },
  localStorage: { getItem: () => null, setItem() {} }, history: { replaceState() {} }, location: { hash: "" },
  requestAnimationFrame() {}, setTimeout, performance, console, Math, JSON, Date, Map, Set,
});

// ---------- driver (same lexical scope as the planner) ----------
const driver = `
renderAll = function () {};
globalThis.__go = async function () {
  await run();
  if (!R) throw Error(el('valMsg').innerHTML || 'planner run failed');
  const nt = R.nt, b = R.best;
  const lane = ln => ({ key: ln.key, f: ln.f, w: ln.w, from: P.startDay + ln.from, to: P.startDay + ln.to,
    planTo: P.startDay + ln.planTo, Q: ln.Q, mode: ln.mode, z: ln.z ?? null, prio: ln.prio,
    abs: ln.abs ?? null, stop: ln.stop != null ? P.startDay + ln.stop : null,
    reduceDay: ln.reduceDay != null ? P.startDay + ln.reduceDay : null, smallQ: ln.smallQ ?? null,
    rop: laneSched(ln) });
  const res = r => ({ mean: r.mean, ci: r.ci, sold: [...r.sold], lost: [...r.lost] });
  return {
    inputs: { startDay: P.startDay, cash0: P.cash0, cap0: P.cap0, wh0: P.wh0, curROP: P.curROP, curQ: P.curQ,
      curMode: P.curMode, reps1: P.reps1, reps2: P.reps2, reviewDays: P.reviewDays, declineStart: P.declineStart,
      fitFrom: P.fitFrom, smoothW: P.smoothW, crossWater: P.crossWater, restart: P.restart,
      orderSizes: P.dem.map(d => [d.a, d.b]) },
    demandInfo: M.info.replace(/<[^>]+>/g, ''),
    forecast: M.lam.map(L => [...L]),
    winner: R.winner, unavailable: R.unavailable, n_networks: R.n,
    alts: R.alts.map(a => { const n = netOf(a.cfg); return { v: a.v, label: ALTLAB[a.v], o: a.cfg.o, cAdd: a.cfg.cAdd,
      sf: a.cfg.sf, siteCapacity: a.cfg.siteCapacity || null, capC: n.capC, capNew: n.capNew,
      buys: n.buys.map(x => ({ kind: x.kind, r: x.r, cap: x.cap ?? null, cost: x.cost })),
      lanes: n.lanes.map(lane), ...res(a.r) }; }),
    best: { o: b.o, cAdd: b.cAdd, sf: b.sf, stage: b.stage || null, endF: b.endF, siteCapacity: b.siteCapacity || null },
    bestR: res(R.bestR),
    capC: nt.capC, capNew: nt.capNew,
    buys: nt.buys.map(x => ({ kind: x.kind, r: x.r, cap: x.cap ?? null, cost: x.cost, delay: x.delay })),
    buys_typical_run: R.rec.buys.map(x => ({ day: P.startDay + x.d, kind: x.kind, r: x.r, cap: x.cap, cost: x.cost,
      ready: P.startDay + x.ready })),
    lanes: nt.lanes.map(lane),
    fixedOP: R.fixedOP,
    rankN: Object.fromEntries(Object.entries(R.rankN).map(([k, rows]) => [k, rows.map(x => ({ v: x.v, ...res(x.r) }))])),
    rankEnd: R.rankL.end.map(x => ({ v: x.v, e: x.e, mean: x.r.mean, ci: x.r.ci })),
  };
};`;
vm.runInContext(code + driver, ctx, { filename: "scg_planner_3day.v4.html" });
const result = await vm.runInContext("__go()", ctx);
fs.writeFileSync(out, JSON.stringify(result, null, 1));
console.log(`planner day ${result.inputs.startDay}: winner ${result.winner}, mean ${Math.round(result.bestR.mean)}`);
