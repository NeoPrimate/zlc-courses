#import "@preview/fletcher:0.5.8" as fl: diagram, node, edge

#set page(paper: "a4", margin: 2cm)
#set text(size: 10.5pt)
#set par(justify: false)
#show heading.where(level: 1): set block(above: 1.4em, below: 0.8em)

// ---------- Excel-style decision tree helper ----------
#let dec(v, ..k) = (kind: "dec", val: v, kids: k.pos())
#let ch(v, ..k) = (kind: "ch", val: v, kids: k.pos())
#let leaf(v) = (kind: "end", val: v, kids: ())
#let br(name, sub, t, dx: 1, best: false) = (name: name, sub: sub, t: t, dx: dx, best: best)

#let DEC = rgb("#2e8b3d")
#let CHN = rgb("#c0392b")
#let END = rgb("#1f5fbf")
#let BEST = rgb("#2e8b3d")

#let tree(t, cw: 3cm, rh: 0.8cm) = {
  let P(x, y) = (x * cw, -y * rh)
  let go(t, x, y0) = {
    if t.kind == "end" {
      let c = box(width: 3em, align(left)[
        #box(baseline: -1pt, polygon(fill: END, (0pt, 3pt), (6pt, 0pt), (6pt, 6pt))) #t.val
      ])
      return ((node(P(x, y0), c, stroke: none, inset: 1pt),), y0, y0 + 1)
    }
    let els = ()
    let res = ()
    let y = y0
    for b in t.kids {
      let (e, yc, yn) = go(b.t, x + b.dx, y)
      els += e
      res.push((b, yc))
      y = yn
    }
    let ym = (res.first().at(1) + res.last().at(1)) / 2
    let shp = if t.kind == "dec" { rect } else { circle }
    let col = if t.kind == "dec" { DEC } else { CHN }
    els.push(node(P(x, ym), none, shape: shp, width: 9pt, height: 9pt, fill: col, stroke: 0.6pt + col.darken(30%)))
    for (b, yc) in res {
      let s = if b.best { 1.8pt + BEST } else { 0.7pt + black }
      let p1 = P(x + 0.22, yc)
      let p2 = P(x + b.dx, yc)
      els.push(edge(P(x, ym), p1, stroke: s))
      els.push(edge(p1, p2, stroke: s, label: text(weight: "bold", b.name), label-side: left, label-sep: 2pt))
      if b.sub != none {
        els.push(edge(p1, p2, stroke: none, label: b.sub, label-side: right, label-pos: 0.3, label-sep: 2pt))
      }
      if b.t.kind != "end" {
        els.push(edge(p1, p2, stroke: none, label: text(fill: (if b.t.kind == "dec" { DEC } else { CHN }))[*#b.t.val*], label-side: right, label-pos: 0.82, label-sep: 2pt))
      }
    }
    (els, ym, y)
  }
  let (els, ym, _) = go(t, 0, 0)
  set text(size: 8pt)
  diagram(spacing: 0pt, node-inset: 0pt, ..els, node(P(-0.35, ym), [*#t.val*], stroke: none))
}

#align(right)[
  Carolina Subiros \
  Ana Sanchis Garcia \
  Vladimir Borel \
]

#align(center)[
  #text(16pt, weight: "bold")[Assignment 3] \
]

= Problem 1

*Setup*
- Next-year demand: CE ∈ {120k, 80k}, Nordic ∈ {60k, 40k}; independent → 4 scenarios, $p = 0.25$ each.
- Capacity: CE plant 100k, Nordic plant 50k.
- Unit margins (price − var. cost − transport):
  - CE plant → CE: $25 - 15 = 10$; CE plant → Nordic: $28 - 15 - 1 = 12$
  - Nordic plant → Nordic: $28 - 17 = 11$; Nordic plant → CE: $25 - 17 - 1 = 7$
- 4 options (CE plant / Nordic plant): DD, DF, FD, FF.
- Per scenario: optimal allocation (LP, max margin s.t. capacity & demand) − fixed costs.

*Profit by scenario (€k)*

#align(center, table(
  columns: 6, align: center + horizon, inset: 5pt,
  stroke: (x, y) => if y == 0 { (bottom: 0.8pt) } else { (bottom: 0.3pt + gray) },
  [*Option*], [*CE 120 / N 60*], [*CE 120 / N 40*], [*CE 80 / N 60*], [*CE 80 / N 40*], [*E[profit]*],
  [D / D], [450], [340], [250], [140], [*295*],
  [D / F], [400], [360], [200], [90], [262.5],
  [F / D], [370], [240], [280], [60], [237.5],
  [F / F], [320], [260], [230], [10], [205],
))

- Flexibility only helps when one market is short and the other has spare capacity (e.g. D/F in CE↑N↓: +20k vs D/D).
- Gain is small (≤ €30k in 1–2 scenarios) vs. extra fixed cost (€50–150k).

*Answer*
- Build *both plants dedicated*. Expected profit = *€295,000/yr*.
- Dominates every flexible option; flexibility is not worth its fixed-cost premium here.

#pagebreak()

*Problem 1 decision tree (€k)*

#align(center, tree(
  dec(295,
    br("CE Ded / N Ded", none, best: true, ch(295,
      br("CE↑ N↑", "0.25", leaf(450)), br("CE↑ N↓", "0.25", leaf(340)),
      br("CE↓ N↑", "0.25", leaf(250)), br("CE↓ N↓", "0.25", leaf(140)))),
    br("CE Ded / N Flex", none, ch(262.5,
      br("CE↑ N↑", "0.25", leaf(400)), br("CE↑ N↓", "0.25", leaf(360)),
      br("CE↓ N↑", "0.25", leaf(200)), br("CE↓ N↓", "0.25", leaf(90)))),
    br("CE Flex / N Ded", none, ch(237.5,
      br("CE↑ N↑", "0.25", leaf(370)), br("CE↑ N↓", "0.25", leaf(240)),
      br("CE↓ N↑", "0.25", leaf(280)), br("CE↓ N↓", "0.25", leaf(60)))),
    br("CE Flex / N Flex", none, ch(205,
      br("CE↑ N↑", "0.25", leaf(320)), br("CE↑ N↓", "0.25", leaf(260)),
      br("CE↓ N↑", "0.25", leaf(230)), br("CE↓ N↓", "0.25", leaf(10)))),
  ),
  cw: 3.6cm, rh: 0.85cm,
))


#pagebreak()

= Problem 2

*a) EMV*
- $"EMV"(d_1) = 0.35(10) + 0.35(45) + 0.30(70) = bold(40.25)$
- $"EMV"(d_2) = 0.35(-20) + 0.35(40) + 0.30(100) = 37.00$
- → *Purchase ($d_1$)*.

*b) EVPI*
- EV w/ perfect info $= 0.35(10) + 0.35(45) + 0.30(100) = 49.25$
- $"EVPI" = 49.25 - 40.25 = bold(9) = \$9,000$

*c) Regret matrix*

#align(center, table(
  columns: 5, align: center, inset: 5pt,
  stroke: (x, y) => if y == 0 { (bottom: 0.8pt) } else { (bottom: 0.3pt + gray) },
  [], [*$s_1$*], [*$s_2$*], [*$s_3$*], [*Max regret*],
  [$d_1$ Purchase], [0], [0], [30], [30],
  [$d_2$ Manufacture], [30], [5], [0], [30],
))

*d) Expected regret*
- $E R(d_1) = 0.30(30) = bold(9)$ (= EVPI, as expected)
- $E R(d_2) = 0.35(30) + 0.35(5) = 12.25$
- → *Purchase ($d_1$)*.

*e) Minimax regret*
- Max regret: $d_1 = 30$, $d_2 = 30$ → *tie*; rule is indifferent.
- Tie-break on expected regret → $d_1$.

*f) Test market*
- $P(I_1) = 0.035 + 0.14 + 0.18 = 0.355$; $P(I_2) = 0.645$
- Posteriors:
  - $I_1$: $P(s_1|I_1) = 0.099$, $P(s_2|I_1) = 0.394$, $P(s_3|I_1) = 0.507$
  - $I_2$: $P(s_1|I_2) = 0.488$, $P(s_2|I_2) = 0.326$, $P(s_3|I_2) = 0.186$
- EV given $I_1$ (before \$1k cost): $d_1 = 54.23$, $d_2 = bold(64.51)$ → *Manufacture*
- EV given $I_2$: $d_1 = bold(32.56)$, $d_2 = 21.86$ → *Purchase*
- EV with sample info $= 0.355(64.51) + 0.645(32.56) = 43.90$
- $"EVSI" = 43.90 - 40.25 = bold(3.65) = \$3,650$ > \$1,000 cost → *do the study*
- Net EV with study $= 42.90$ > 40.25
- Efficiency $= 3.65 / 9 = 40.6%$

*Optimal strategy*
- Conduct test → if favourable ($I_1$): *manufacture*; if unfavourable ($I_2$): *purchase*. EV = *\$42,900*.

#pagebreak()

*Problem 2 decision tree (k\$, leaf payoffs net of \$1k test cost)*

#align(center, tree(
  dec(42.9,
    br("Test", "−1", best: true, ch(42.9,
      br("Favourable I1", "0.355", best: true, dec(63.51,
        br("Purchase d1", none, ch(53.23,
          br("Low", "0.099", leaf(9)), br("Med", "0.394", leaf(44)), br("High", "0.507", leaf(69)))),
        br("Manufacture d2", none, best: true, ch(63.51,
          br("Low", "0.099", leaf(-21)), br("Med", "0.394", leaf(39)), br("High", "0.507", leaf(99)))),
      )),
      br("Unfavourable I2", "0.645", best: true, dec(31.56,
        br("Purchase d1", none, best: true, ch(31.56,
          br("Low", "0.488", leaf(9)), br("Med", "0.326", leaf(44)), br("High", "0.186", leaf(69)))),
        br("Manufacture d2", none, ch(20.86,
          br("Low", "0.488", leaf(-21)), br("Med", "0.326", leaf(39)), br("High", "0.186", leaf(99)))),
      )),
    )),
    br("No test", "0", dx: 2, dec(40.25,
      br("Purchase d1", none, ch(40.25,
        br("Low", "0.35", leaf(10)), br("Med", "0.35", leaf(45)), br("High", "0.30", leaf(70)))),
      br("Manufacture d2", none, ch(37,
        br("Low", "0.35", leaf(-20)), br("Med", "0.35", leaf(40)), br("High", "0.30", leaf(100)))),
    )),
  ),
  cw: 3.1cm, rh: 0.78cm,
))

#pagebreak()

= Problem 3

*Model*
- $A tilde U(2, 14)$, $B tilde U(4, 12)$, $C tilde U(2, 13)$, $D tilde U(12, 18)$, $E tilde U(3, 7)$, $F tilde U(3, 7)$
- Makespan $M = A + max(max(B, C) + E + F, space D)$
- 1000 runs (NumPy, seed 510); same random numbers reused across part (d).

#align(center, {
  set text(size: 9pt)
  let t(n, d) = [*#n* \ #text(size: 7.5pt)[#d]]
  diagram(
    node-stroke: 0.7pt, node-inset: 7pt, node-fill: rgb(blue.transparentize(90%)), spacing: (1.6cm, 0.9cm),
    node((0, 1), [*Start*], shape: rect, corner-radius: 5pt),
    node((1, 1), t("A", "Req. analysis"), shape: rect, corner-radius: 5pt),
    node((2, 0), t("B", "Programming"), shape: rect, corner-radius: 5pt),
    node((2, 1), t("C", "Hardware"), shape: rect, corner-radius: 5pt),
    node((2, 2), t("D", "Training"), shape: rect, corner-radius: 5pt),
    node((3, 0.5), t("E", "Implement."), shape: rect, corner-radius: 5pt),
    node((4, 0.5), t("F", "Testing"), shape: rect, corner-radius: 5pt),
    node((5, 1.5), [*End*], shape: rect, corner-radius: 5pt),
    edge((0, 1), (1, 1), "-|>"),
    edge((1, 1), (2, 0), "-|>"), edge((1, 1), (2, 1), "-|>"), edge((1, 1), (2, 2), "-|>"),
    edge((2, 0), (3, 0.5), "-|>"), edge((2, 1), (3, 0.5), "-|>"),
    edge((3, 0.5), (4, 0.5), "-|>"), edge((4, 0.5), (5, 1.5), "-|>"),
    edge((2, 2), (5, 1.5), "-|>"),
  )
})

*a) Makespan*
- Mean makespan ≈ *27.50 weeks* (sd ≈ 4.20).
- Path $A$–$B|C$–$E$–$F$ is critical in ≈ 90% of runs; $A$–$D$ in ≈ 10%.

*b) On-time probability (due date = now + 27.50 wks)*
- $P(M <= 27.50) approx bold(50.6%)$ (≈ coin flip — due date = mean).

*c) Expected penalty*
- $P("late") approx 49.4%$ → E[penalty] = 0.494 × \$100,000 ≈ *\$49,400*

*d) Reduce Task A pessimistic duration (due date fixed at 27.50)*

#align(center, table(
  columns: 6, align: center, inset: 5pt,
  stroke: (x, y) => if y == 0 { (bottom: 0.8pt) } else { (bottom: 0.3pt + gray) },
  [*Max A (wks)*], [*Mean M*], [*P(late)*], [*E[penalty] \$*], [*Reduction cost \$*], [*Total \$*],
  [8], [24.55], [0.169], [16,900], [36,000], [52,900],
  [9], [25.04], [0.220], [22,000], [30,000], [52,000],
  [10], [25.53], [0.276], [27,600], [24,000], [51,600],
  [11], [26.02], [0.349], [34,900], [18,000], [52,900],
  [12], [26.51], [0.402], [40,200], [12,000], [52,200],
  [13], [27.00], [0.453], [45,300], [6,000], [51,300],
  [*14*], [*27.50*], [*0.494*], [*49,400*], [*0*], [*49,400*],
))

- Each week cut: \$6,000 cost vs. ≈ \$4,000–6,000 penalty saving → never pays.
- → Keep max(A) = *14 weeks* (no reduction). Min expected cost ≈ *\$49,400*.
- Robust: a 2M-run check gives the same ranking (14 wks best by ≈ \$1,600).