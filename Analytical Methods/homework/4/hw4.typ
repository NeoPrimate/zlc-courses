#import "@preview/fletcher:0.5.8" as fl: diagram, node, edge

#set page(paper: "a4", margin: 2cm)
#set text(size: 10.5pt)
#show heading.where(level: 1): set block(above: 1.4em, below: 0.8em)

#let tbl(..args) = table(
  align: center, inset: 5pt,
  stroke: (x, y) => if y == 0 { (bottom: 0.8pt) } else { (bottom: 0.3pt + gray) },
  ..args,
)

// birth–death chain: states (labels), up-rates, down-rates
#let chain(states, up, down, more: false) = {
  set text(size: 9pt)
  let n = states.len()
  let els = ()
  for (i, s) in states.enumerate() {
    els.push(node((i, 0), s, shape: circle, width: 2.2em, height: 2.2em,
      fill: rgb("#fde3c4"), stroke: 0.8pt))
  }
  for i in range(n - 1) {
    els.push(edge((i, 0), (i + 1, 0), "-|>", bend: 35deg, label: up.at(i), label-side: left))
    els.push(edge((i + 1, 0), (i, 0), "-|>", bend: 35deg, label: down.at(i), label-side: left))
  }
  if more {
    els.push(edge((n - 1, 0), (n, 0), "-|>", bend: 35deg, label: up.at(n - 1), label-side: left))
    els.push(edge((n, 0), (n - 1, 0), "-|>", bend: 35deg, label: down.at(n - 1), label-side: left))
    els.push(node((n, 0), $dots.c$, stroke: none))
  }
  align(center, diagram(spacing: 1.7cm, ..els))
}

#align(right)[
  Yago Martinez \
  Yogi Kulwant Singh \
  Vladimir Borel \
]

#align(center)[
  #text(16pt, weight: "bold")[Assignment 4, Part 1] \
]

= Problem 1 — Burrito King (M/M/1/3)

*Setup*
- $lambda = 0.5$ cars/min, $mu = 1\/0.75 = 1.333$ cars/min, $rho = lambda\/mu = 0.375$
- Capacity $K = 3$ (1 in service + 2 waiting).
- $p_n = rho^n (1 - rho) \/ (1 - rho^(K+1))$, $n = 0, dots, K$

#chain(($0$, $1$, $2$, $3$), ($lambda$, $lambda$, $lambda$), ($mu$, $mu$, $mu$))

*a)*

#align(center, tbl(columns: 5,
  [$n$], [0], [1], [2], [3],
  [$p_n$], [0.6376], [0.2391], [0.0897], [0.0336],
))

- $L = sum n p_n = bold(0.519)$ cars
- $lambda_"eff" = lambda (1 - p_3) = 0.483$ cars/min
- $W = L \/ lambda_"eff" = bold(1.075)$ min ($approx 64.5$ s)
- Utilization (server busy) $= 1 - p_0 = bold(0.362)$ (offered load $rho = 0.375$)
- Fraction lost $= p_3 = bold(3.36%)$
- (Extra: $L_q = 0.157$ cars, $W_q = 0.325$ min)

*b) Extra spaces*
- Arrivals/month $= 0.5 times 60 times 24 times 30 = #"21,600"$ cars (30-day month)
- Monthly cost $= 200 times ("extra spaces") + 2 times #"21,600" times p_K$

#align(center, tbl(columns: 6,
  [*Extra*], [*K*], [*$p_K$*], [*Lost cars/mo*], [*Lost \$*], [*Total \$/mo*],
  [0], [3], [0.03362], [726.3], [1,452.6], [1,452.6],
  [1], [4], [0.01245], [269.0], [537.9], [737.9],
  [*2*], [*5*], [*0.00465*], [*100.4*], [*200.8*], [*600.8*],
  [3], [6], [0.00174], [37.6], [75.2], [675.2],
  [4], [7], [0.00065], [14.1], [28.2], [828.2],
))

- → Lease *2 additional spaces* ($K = 5$). Cost ≈ *\$601/month* (vs \$1,453 now).

= Problem 2 — Inventory with one-for-one replenishment

*Setup*
- $N$ = outstanding orders. Each demand triggers one order; each order is independent and takes $"Exp"(1)$ h.
- → $N$ behaves as M/M/$infinity$: $lambda = 2$/h, $mu = 1$/h per order.
- Stock on hand $= max(4 - N, 0)$; waiting customers $= max(N - 4, 0)$.

#chain(($0$, $1$, $2$, $3$, $4$, $5$), ($2$, $2$, $2$, $2$, $2$, $2$), ($1$, $2$, $3$, $4$, $5$, $6$), more: true)

*a) Equilibrium probabilities*
- Balance: $2 p_(i-1) = i p_i$ → $p_i = e^(-2) 2^i \/ i!$ (Poisson, mean 2)

#align(center, tbl(columns: 10,
  [$i$], [0], [1], [2], [3], [4], [5], [6], [7], [8],
  [$p_i$], [0.1353], [0.2707], [0.2707], [0.1804], [0.0902], [0.0361], [0.0120], [0.0034], [0.0009],
))

*b) Mean stock*
- $E[max(4 - N, 0)] = 4 p_0 + 3 p_1 + 2 p_2 + 1 p_3 = bold(2.075)$ units

*c) Empty shelf on arrival*
- PASTA: $P(N >= 4) = 1 - (p_0 + p_1 + p_2 + p_3) = bold(0.1429)$

*d) Waiting customers & wait*
- $L_q = E[max(N - 4, 0)] = E[N] - 4 + E["stock"] = 2 - 4 + 2.075 = bold(0.0751)$ customers
- Little: $W_q = L_q \/ lambda = 0.0751 \/ 2 = bold(0.0376)$ h $approx bold(2.25)$ min (over all customers)
- Given a customer has to wait: $W_q \/ P(N >= 4) = 0.263$ h ≈ 15.8 min

= Problem 3 — MTA bus repairs (M/M/1, crew = 1 server)

*Setup*
- $lambda = 1$ bus/h; crew of $k$: $mu = k \/ 2$ buses/h (needs $k >= 3$ for stability, $mu > lambda$)
- Buses in shop: $L = lambda \/ (mu - lambda) = 1 \/ (k\/2 - 1)$
- Cost/h $= 10 k + 40 L$ (8-h days apply to both → same per-hour comparison)

#align(center, tbl(columns: 5,
  [*Crew k*], [*$mu$ (/h)*], [*L (buses)*], [*Crew \$/h*], [*Total \$/h*],
  [1–2], [0.5–1], [∞], [—], [∞ (unstable)],
  [3], [1.5], [2.000], [30], [110.00],
  [4], [2.0], [1.000], [40], [80.00],
  [*5*], [*2.5*], [*0.667*], [*50*], [*76.67*],
  [6], [3.0], [0.500], [60], [80.00],
  [7], [3.5], [0.400], [70], [86.00],
))

- → Crew of *5 mechanics*. Min expected cost ≈ *\$76.67/h* (≈ \$613/8-h day).