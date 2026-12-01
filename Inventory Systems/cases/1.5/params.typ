// ============================================================
//  Supply Chain Game — game-specific values
//  Demand history and day-730 state come from the game exports in data/.
//  The decision log is the plan, and the outcome is still MOCK: update
//  both with what was actually done and the final cash.
// ============================================================

#import "data.typ": *

// ---------- Demand history, days 1–730 (headquarters plots) ----------
// data/processed/daily.csv is built from the game's .xlsx exports by data/convert.py
// (columns documented there; all integers, one row per day)
#let demand-history = csv("data/processed/daily.csv", row-type: dictionary).map(row => (
  day: int(row.day),
  demand: int(row.demand),
  lost: int(row.lost),
  shipped: int(row.shipped),
  warehouse: int(row.warehouse),
  in-transit: int(row.in_transit),
  wip: int(row.wip),
  cash: int(row.cash_k) * 1000, // $ (game rounds to thousands)
))

#let demand-series = demand-history.map(r => r.demand)
#let lost-series = demand-history.map(r => r.lost)

// Year 1 = days 1–365, year 2 = days 366–730
#let demand-year(y) = demand-history.filter(r => r.day > (y - 1) * 365 and r.day <= y * 365)

// ---------- State when we take control (day 730) ----------
#let state-730 = (
  cash: 2738867.06,             // $ (header at day 730)
  capacity: 20,                 // drums/day
  order-point: 300,             // drums (warehouse + in transit + WIP)
  batch-size: 150,              // drums
  shipping-method: "truck",     // "truck" | "mail"
  inventory-warehouse: 260,     // drums
  inventory-in-transit: 0,      // drums
  wip: 150,                     // drums in production
)

// ---------- Our decisions during the game (History menu) ----------
// One entry per change; omit fields that did not change.
// PLAN from the simulation (years 3–4 assumed to repeat years 1–2);
// replace with the real History-menu entries once played.
#let decision-log = (
  (day: 730, capacity: 45, batch-size: 200, order-point: 2000,
    note: "add 25 drums/day; full trucks; high R to pre-build stock for the peak"),
  (day: 1350, order-point: 0, note: "stop ordering; sell down stock before day 1460"),
)

// Simulated gain in cash (days 731–1460, value at day 1460) for each
// capacity addition, with the best order point and stop day for each
#let capacity-study = (
  (add: 0, gain-lag0: 3570637, gain-lag90: 3570637),
  (add: 20, gain-lag0: 4576585, gain-lag90: 4213872),
  (add: 25, gain-lag0: 4671951, gain-lag90: 4249170),
  (add: 30, gain-lag0: 4603073, gain-lag90: 4368306),
)

// ---------- Outcome (day 1460) ----------
#let outcome = (
  final-cash: 3000000,          // $ (Cash menu at day 1460)
)

// ---------- Benchmarks (no other teams needed) ----------
// Forecast for days 731–1460: demand is seasonal with no trend, so the
// two remaining years are expected to look like the two years of history.
#let forecast-demand = demand-series.sum()

// Upper bound: every drum demanded is sold at the best margin (full trucks),
// ignoring capacity limits, holding costs, leftover stock and interest.
#let upper-bound-cash = state-730.cash + forecast-demand * unit-margin(200, "truck")

// Share of that bound the team actually achieved (cash gained / possible gain)
#let performance-ratio = (
  (outcome.final-cash - state-730.cash) / (upper-bound-cash - state-730.cash)
)