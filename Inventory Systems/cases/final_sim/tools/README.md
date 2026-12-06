# SCG 3-day game: analysis tools

These files were copied from Claude's temporary scratchpad on 6 Dec 2026, so they would not be lost. They need **Node.js** only (no packages).

| File | What it does |
|---|---|
| `rd2.js` | Reads an `.xlsx` export from the game (the first sheet) and writes its rows as JSON. Usage: `node rd2.js "export.xlsx" out.json` |
| `endsim.js` | Endgame simulation from day 1165 (demand data in `dl2\`). Used for the day-1174 cross-check |
| `endsim2.js` | Same model, re-based on day 1240 (`nd7\`) |
| `endsim3.js` | Same model, re-based on day 1374 (`nd8\`) |
| `endsim4.js` | Same model, re-based on day 1421 (`nd9\`). Adds `farMain` (Fardo warehouse as last resort for the mainland), and the `sorLvl` and `farM` demand options |
| `endsim4b.js` | `endsim4` plus `farFirst`, a worst-case test where Fardo is tried *first* for some regions |
| `search.js` | Grid search of stop days and final batch sizes on 150 training runs, checked on 400 test runs (uses `endsim.js`) |
| `tune3.js` | Smaller tuning of stop days around the plan (uses `endsim3.js`) |
| `patch_v4.js` | Turned `scg_planner_3day.v3.html` into v4: it puts the endgame rows into the Schedule table. Usage: `node patch_v4.js ..\..\scg_planner_3day.v4.html` |
| `dl2\`, `nd7\`, `nd8\`, `nd9\` | Parsed exports (demand, finished goods, WIP, cash, lost demand) that the simulations read |
| `early_python\` | Earlier analysis in Python (demand statistics, lost-demand checks, demand history for the planner). Python was available in late November but not on 4 Dec |

## The simulation in one paragraph
Each `endsimN.js` starts from the real position on its day: cash, warehouse stock, trucks on the road and batches in production, all hand-copied from the exports into the file. It then steps day by day to day 1460:
- **Demand:** Calopeia follows the shape of one of the past years (picked at random per scenario), scaled to this year's level, ±8%. Sorange follows a linear trend fitted from day 1000, with a random slope error (or a flat level with `sorLvl`). Tyran is its average since day 1000, ±20%. Fardo is its average since day 1000, ±15% (or `farM`). Entworpe comes only as 250-drum orders, with a random average rate of 4–18 drums a day per scenario. Every region is scaled by `mult` and falls linearly to 0 from day 1430 to 1460. Daily demand is Poisson around these means and arrives as small orders in random order.
- **Order filling:** each order goes to the first allowed warehouse that can fill it in full. If none can, the first one with any stock fills part of it, and the rest is lost at once.
- **Production and cash:** factories start a batch when stock plus en route reaches the order point, and stop as the policy's `stops` list says. Cash pays $1,500 + $1,000 per drum per batch, $15k per truck, fulfilment $150/$200/$400 and holding cost, and earns 10% a year interest.

Policies are compared on the **same random scenarios** (common random numbers), so differences are not noise.

Example (day-1421 model):
```
node -e "const {sim,makeScen}=require('./endsim4.js'); const r=sim({stops:[[[1421,200],[1425,0]],[[1430,0]],[[1421,0]]],farMain:[1421,1461]}, makeScen(1,{sorLvl:114,farM:9})); console.log(r)"
```
`stops` has one list per factory (Calopeia, Sorange, Fardo) of `[from day, quantity]`.

**Known gaps:**
- The model loses an unfilled order at once and allows part-fills. The real game lets an order wait 1 day, then loses it.
- The starting position (cash, stock, trucks, batches) is typed into each file by hand. Re-check it against the exports before trusting a run.
- At day 1421 it projected $26.80M for the plan we used. The actual result was about $26.44M; see `SCG_autopsy.md` for that gap.
