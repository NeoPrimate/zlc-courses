// Quick look at the game data (days 1–730) from data/processed/daily.csv
#import "@preview/lilaq:0.6.0" as lq
#import "params.typ": *

#set page(width: 18cm, height: auto, margin: 1cm)
#set text(font: "Helvetica", size: 8pt)
#show heading: set block(above: 1.4em, below: 0.8em)

#let h = demand-history
#let days = h.map(r => r.day)
#let col(key) = h.map(r => r.at(key))

// Centered moving average over `w` days (shorter window at the edges)
#let moving-avg(xs, w: 30) = {
  let n = xs.len()
  range(n).map(i => {
    let lo = calc.max(0, i - calc.div-euclid(w, 2))
    let hi = calc.min(n, lo + w)
    xs.slice(lo, hi).sum() / (hi - lo)
  })
}

#let diagram = lq.diagram.with(
  width: 100%,
  height: 5cm,
  xlabel: [day],
  xlim: (0, 731),
  xaxis: (ticks: range(0, 731, step: 73)),
  legend: (position: top + left),
)
#let line = (mark: none, stroke: 0.8pt)
#let year-split = lq.vlines(365.5, stroke: (paint: gray, dash: "dashed"))

= Demand, sales and lost demand

#diagram(
  ylabel: [drums/day],
  legend: (position: top + right),
  year-split,
  lq.plot(days, col("demand"), ..line, stroke: 0.5pt + blue.lighten(50%), label: [demand]),
  lq.plot(days, moving-avg(col("demand")), ..line, stroke: 1.5pt + blue, label: [demand, 30-day avg]),
  lq.plot(days, moving-avg(col("shipped")), ..line, stroke: 1.5pt + green.darken(20%), label: [shipped, 30-day avg]),
  lq.plot(days, moving-avg(col("lost")), ..line, stroke: 1.5pt + red, label: [lost, 30-day avg]),
  lq.hlines(factory.capacity, stroke: (paint: black, dash: "dotted"), label: [capacity (#factory.capacity/day)]),
)

#diagram(
  ylabel: [drums (cumulative)],
  year-split,
  lq.plot(days, col("demand").fold((), (acc, x) => acc + (acc.at(-1, default: 0) + x,)), ..line, stroke: 1.5pt + blue, label: [demand]),
  lq.plot(days, col("shipped").fold((), (acc, x) => acc + (acc.at(-1, default: 0) + x,)), ..line, stroke: 1.5pt + green.darken(20%), label: [shipped]),
  lq.plot(days, col("lost").fold((), (acc, x) => acc + (acc.at(-1, default: 0) + x,)), ..line, stroke: 1.5pt + red, label: [lost]),
)

= Inventory (end of day)

#diagram(
  ylabel: [drums],
  year-split,
  lq.plot(days, col("warehouse"), ..line, step: end, stroke: 0.8pt + blue, label: [warehouse]),
  lq.plot(days, col("in-transit"), ..line, step: end, stroke: 0.8pt + orange, label: [in transit (truck)]),
  lq.plot(days, col("wip"), ..line, step: end, stroke: 0.8pt + gray, label: [WIP]),
)

#diagram(
  ylabel: [drums],
  xlim: (640, 731),
  xaxis: (ticks: range(640, 731, step: 10)),
  title: [zoom: last 90 days],
  lq.plot(days, col("warehouse"), ..line, step: end, stroke: 1pt + blue, label: [warehouse]),
  lq.plot(days, col("in-transit"), ..line, step: end, stroke: 1pt + orange, label: [in transit (truck)]),
  lq.plot(days, col("wip"), ..line, step: end, stroke: 1pt + gray, label: [WIP]),
)

= Cash

#diagram(
  ylabel: [cash (\$ millions)],
  year-split,
  lq.plot(days, col("cash").map(c => c / 1e6), ..line, stroke: 1.5pt + black),
)

= Seasonal decomposition of demand

Additive `statsmodels.tsa.seasonal.seasonal_decompose`, period 365 days (`data/decompose.py`). The trend is a centred 365-day moving average, so it only exists for days 183–548. With only two years of data, each day of the year has a single detrended value: the raw seasonal component copies that day's noise and the residual is close to zero. The 31-day smoothed seasonal component is the usable seasonal shape.

#let num(s) = if s == "" { float.nan } else { float(s) }
#let dec = csv("data/processed/decomposition.csv", row-type: dictionary)
#let dcol(key) = dec.map(r => num(r.at(key)))
#let ddays = dec.map(r => int(r.day))
#let panel = diagram.with(height: 3.2cm, legend: (position: top + right))

#panel(
  ylabel: [observed],
  xlabel: none,
  year-split,
  lq.plot(ddays, dcol("observed"), ..line, stroke: 0.6pt + blue),
)
#panel(
  ylabel: [trend],
  xlabel: none,
  ylim: (0, 80),
  year-split,
  lq.plot(ddays, dcol("trend"), ..line, stroke: 1.5pt + black),
)
#panel(
  ylabel: [seasonal],
  xlabel: none,
  year-split,
  lq.plot(ddays, dcol("seasonal"), ..line, stroke: 0.5pt + gray, label: [raw]),
  lq.plot(ddays, dcol("seasonal_smooth"), ..line, stroke: 1.5pt + orange, label: [31-day smoothed]),
)
#panel(
  ylabel: [residual],
  year-split,
  lq.plot(ddays, dcol("resid"), ..line, stroke: 0.6pt + red),
)
