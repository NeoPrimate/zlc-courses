// ============================================================
//  Supply Chain Game — Jacobs Industries: case parameters
//  Units: $, drums, days (unless the field name says otherwise)
// ============================================================

// ---------- Timeline ----------
#let timeline = (
  start-day: 730,              // control starts
  end-day: 1460,               // demand → 0, inventory & capacity obsolete
  horizon: 730,                // days under our control
  days-per-year: 365,
  sim-days-per-real-day: 11680,
  real-seconds-per-sim-day: 86400 / 11680, // ≈ 7.4 s
  game-minutes: 90,
)

// ---------- Market ----------
#let market = (
  region: "Calopeia",
  price: 1450,                 // $/drum
  fulfillment-cost: 150,       // $/drum, warehouse → customer (incl. mailing)
  avg-order-size: 7.5,         // "7 or 8 drums", highly random
  max-response-hours: 24,      // else order lost to a competitor
  lost-demand-hurts-future: false,
  seasonal: true,
  long-run-trend: none,
)

// ---------- Factory ----------
#let factory = (
  capacity: 20,                // drums/day, initial
  capacity-cost: 50000,        // $ per extra drum/day
  capacity-retirable: false,
  batch-setup-cost: 1500,      // $/batch
  unit-cost: 1000,             // $/drum
)

// ---------- Factory → warehouse transport ----------
#let shipping = (
  truck: (fixed-cost: 15000, unit-cost: 0, capacity: 200, lead-time: 7),
  mail: (fixed-cost: 0, unit-cost: 150, capacity: 1, lead-time: 1),
)

// ---------- Holding & finance ----------
#let holding = (
  cost-per-drum-year: 100,     // in transit or in warehouse; none for WIP
  cost-per-drum-day: 100 / 365,
)

#let finance = (
  interest-annual: 0.10,       // earned on cash, compounded daily
  interest-daily: 0.10 / 365,
)

// ---------- Decision variables ----------
#let decisions = (
  "capacity",                  // drums/day (purchase only)
  "order-point",               // FG inventory (in transit + warehouse) that triggers a batch
  "batch-size",                // integer drums per batch
  "shipping-method",           // "truck" | "mail"
)

// ============================================================
//  Helper functions
// ============================================================

// Production cost of one batch of q drums
#let batch-cost(q) = factory.batch-setup-cost + factory.unit-cost * q

// Transport cost of one batch of q drums ("truck" | "mail")
#let ship-cost(q, method) = {
  let m = shipping.at(method)
  m.fixed-cost * calc.ceil(q / m.capacity) + m.unit-cost * q
}

// Cash needed to start a batch (production + shipping are paid up front)
#let batch-cash(q, method) = batch-cost(q) + ship-cost(q, method)

// Landed cost per drum, incl. fulfillment to the customer
#let unit-landed-cost(q, method) = batch-cash(q, method) / q + market.fulfillment-cost

// Contribution margin per drum sold
#let unit-margin(q, method) = market.price - unit-landed-cost(q, method)

// Economic order quantity; d = demand in drums/day, fixed = fixed cost per order
#let eoq(d, fixed) = calc.sqrt(2 * d * fixed / holding.cost-per-drum-day)

// Cost of adding n drums/day of capacity
#let capacity-cost(n) = factory.capacity-cost * n

// Value at day 1460 of $x held from `day` (10 %/yr, daily compounding)
#let fv(x, day) = x * calc.pow(1 + finance.interest-daily, timeline.end-day - day)