// ============================================================
//  Analytical Methods: Queuing Theory + Decision Analysis
//  Cheatsheet (Typst). Compile: typst compile cheatsheet.typ
//  Notation follows the course formula sheet (λ, μ, c, ρ, L, Lq, W, Wq, Pn).
// ============================================================

#set page(paper: "a4", margin: 2mm, columns: 2, footer: none)
#set columns(gutter: 9pt)
#set text(font: ("Helvetica Neue", "Helvetica", "Inter", "DejaVu Sans"), size: 6.7pt, lang: "en")
#set par(leading: 0.45em, spacing: 0.6em, justify: false)
#set list(indent: 0.4em, body-indent: 0.35em, spacing: 0.4em)
#set enum(indent: 0.2em, body-indent: 0.35em, spacing: 0.4em)
#set table(inset: (x: 3pt, y: 2.2pt), stroke: 0.4pt + luma(170))
#show math.equation: set text(size: 6.9pt)
#show math.equation.where(block: true): set text(size: 6.9pt)
#show math.equation.where(block: true): set block(above: 4pt, below: 4pt)

// ---------- colours & helpers ----------
#let qcol = rgb("#1f5fa8")   // queuing
#let dcol = rgb("#a8321f")   // decision analysis
#let ok = rgb("#1d7a3a")

#let sec(title, col) = block(width: 100%, fill: col, inset: (x: 5pt, y: 3pt), radius: 2pt,
  text(white, weight: "bold", size: 9.5pt, title))

#let card(title, col: qcol, body) = block(width: 100%, breakable: true,
  stroke: (left: 2pt + col, rest: 0.4pt + col.lighten(60%)), inset: 4pt, radius: 1.5pt,
  above: 5pt, below: 5pt,
  [#text(col, weight: "bold", size: 7.6pt, title) \ #v(-1pt) #body])

#let tip(body) = block(width: 100%, fill: rgb("#fff6d6"), inset: 3pt, radius: 1.5pt, above: 3pt, below: 3pt,
  text(size: 6.6pt)[*⚠ * #body])

#let hl(x) = text(fill: ok, weight: "bold", x)


// ---------- formula table: one formula per row ----------
// usage: #ftab([param], $ formula $, [meaning], ...)
#let ftab(..cells) = {
  show math.equation.where(block: true): set block(above: 0pt, below: 0pt)
  show math.equation.where(block: true): set align(left)
  block(above: 3pt, below: 3pt, table(
    columns: (auto, 1fr, 0.95fr),
    align: (left + horizon, left + horizon, left + horizon),
    stroke: (x, y) => (bottom: 0.3pt + luma(205)),
    inset: (x: 3pt, y: 3.2pt),
    table.header(text(6.4pt, fill: luma(110))[*Param*], text(6.4pt, fill: luma(110))[*Formula*], text(6.4pt, fill: luma(110))[*Meaning*]),
    ..cells.pos().map(c => if type(c) == content { c } else { [#c] }),
  ))
}

// ---------- tiny decision-tree drawing kit (no packages needed) ----------
#let dnode(x, y) = place(top + left, dx: x - 4pt, dy: y - 4pt, rect(width: 8pt, height: 8pt, fill: rgb("#dbe7f7"), stroke: 0.7pt))
#let cnode(x, y) = place(top + left, dx: x - 4pt, dy: y - 4pt, circle(radius: 4pt, fill: rgb("#f7e3db"), stroke: 0.7pt))
#let edge(x1, y1, x2, y2, lab: none, below: false) = {
  place(top + left, line(start: (x1, y1), end: (x2, y2), stroke: 0.5pt))
  if lab != none { place(top + left, dx: (x1 + x2) / 2 - 18pt, dy: (y1 + y2) / 2 + (if below { 1pt } else { -9.5pt }),
    box(width: 36pt, align(center, text(5.6pt, lab)))) }
}
#let val(x, y, v) = place(top + left, dx: x - 14pt, dy: y - 13pt, box(width: 28pt, align(center, text(6pt, fill: ok, weight: "bold", v))))
#let pay(x, y, v) = place(top + left, dx: x + 2pt, dy: y - 3.5pt, text(6pt, v))
#let cut(x, y) = place(top + left, dx: x - 2pt, dy: y - 4pt, text(7pt, weight: "bold", fill: dcol, "//"))

// ============================================================
#align(center)[#text(11pt, weight: "bold")[Queuing & Decision Analysis · Exam Cheatsheet]]
#v(-2pt)

#sec([PART A · QUEUING THEORY], qcol)

#card[A1 · Exam procedure (every queuing question)][
+ *Rates, same unit.* $lambda$ = arrivals/time, $mu$ = services/time *per server* $= 1 slash ("mean service time")$. "One every 3 min" → 20/h. Convert everything to /h (or /min) *before* plugging in.
+ *Identify the model* (flowchart A4). Write it explicitly, e.g. "M/M/1/K with K = 11".
+ *Stability:* need $lambda < c mu$ ($rho < 1$), except /K and /∞ models (always stable).
+ Compute $rho$, $P_0$, then $L_q$ from the model's formula.
+ Get the rest with *Little's law* (A2). For /K use $lambda_e$!
+ Answer what was asked, with units (h → ×60 for minutes). Compare options in a small table.
]

#card[A2 · Notation & Little's law (valid for every model)][
#{
  show math.equation.where(block: true): set block(above: 0pt, below: 0pt)
  show math.equation.where(block: true): set align(left)
  let h(x) = text(6.4pt, fill: luma(110), weight: "bold", x)
  block(above: 3pt, below: 4pt, table(
    columns: (auto, 1.1fr, 1fr),
    align: (left + horizon, left + horizon, left + horizon),
    stroke: (x, y) => (bottom: 0.3pt + luma(205)),
    inset: (x: 3pt, y: 3.2pt),
    table.header(h[Symbol], h[Meaning], h[Formula / example]),
    [$lambda$], [on average, $lambda$ customers arrive per time unit (a rate, not a time!)], $ 1 / "mean time between arrivals" $,
    [$1 slash lambda$], [on average, a new customer arrives every $1 slash lambda$], ["one every 50 min" → $lambda = 60 slash 50 = 1.2$/h],
    [$lambda_e$], [on average, $lambda_e$ customers actually get in; use it instead of $lambda$ in Little's law for /K], $ lambda(1 - P_K) $,
    [$mu$], [one busy server finishes $mu$ customers per time unit], $ 1 / "mean service time" $,
    [$1 slash mu$], [serving one customer takes $1 slash mu$ on average], ["25 min per haircut" → $mu = 60 slash 25 = 2.4$/h],
    [$c$ (or $s$)], [number of servers working in parallel], [],
    [$rho$], [each server is busy $rho times 100$ % of the time; on average $r = lambda slash mu = c rho$ servers are busy (/K: $rho$ can exceed 1, real busy share $= 1 - P_0$)], $ lambda_e / (c mu) $,
    [$L$], [on average, $L$ customers are in the system (line + service) at a random moment], [],
    [$L_q$], [on average, $L_q$ customers are waiting in line], [],
    [$W$], [average time a customer spends from arrival to leaving], [],
    [$W_q$], [average wait in line before service starts], [],
    [$P_n$], [$P_n times 100$ % of the time there are exactly $n$ customers], [],
    [$P_0$], [$P_0 times 100$ % of the time the system is empty (server idle)], [],
  ))
}
#tip[*Rate or time?* "X per hour" is already a rate → use X. "Every X min" / "takes X min" is a *time* → rate = 60 / X per hour.]
*Little's law converter.* Find the row of what you're *given*, read across to what you *want*. Needs $lambda_e$ and $mu$ first (for /K: $lambda_e = lambda(1 - P_K)$; otherwise $lambda_e = lambda$).
#{
  show math.equation: set text(size: 7.1pt)
  let h(x) = text(fill: luma(90), weight: "bold", x)
  let d = table.cell(fill: luma(235))[—]
  table(
    columns: (auto, 1fr, 1fr, 1fr, 1fr),
    align: center + horizon,
    inset: (x: 2pt, y: 5pt),
    stroke: 0.4pt + luma(180),
    table.header(h[given ↓ / want →], h[$L$], h[$L_q$], h[$W$], h[$W_q$]),
    h[$L$], d, $display(L - lambda_e / mu)$, $display(L / lambda_e)$, $display(L / lambda_e - 1 / mu)$,
    h[$L_q$], $display(L_q + lambda_e / mu)$, d, $display(L_q / lambda_e + 1 / mu)$, $display(L_q / lambda_e)$,
    h[$W$], $display(lambda_e W)$, $display(lambda_e (W - 1 / mu))$, d, $display(W - 1 / mu)$,
    h[$W_q$], $display(lambda_e (W_q + 1 / mu))$, $display(lambda_e W_q)$, $display(W_q + 1 / mu)$, d,
  )
}
#text(6.8pt)[The two building blocks: *number = rate × time* ($L = lambda_e W$, $L_q = lambda_e W_q$) and *system = line + service* ($W = W_q + 1 slash mu$, $L = L_q + lambda_e slash mu$).]
]

#card[A3 · Poisson / exponential toolkit][
#ftab(
  [$P(N = n)$], $ P(N = n) = ((lambda T)^n e^(-lambda T)) / n! $, [chance exactly $n$ customers arrive in T],
  [$E[N]$], $ lambda T $, [on average, $lambda T$ customers arrive in T],
  [$P(N >= 1)$], $ 1 - e^(-lambda T) $, [chance at least one customer arrives in T],
  [$P(N <= k)$], $ sum_(n=0)^k ((lambda T)^n e^(-lambda T)) / n! $, [chance no more than $k$ arrive in T],
  [$P(N > k)$], $ 1 - sum_(n=0)^k ((lambda T)^n e^(-lambda T)) / n! $, [chance $k+1$ or more arrive in T],
  [$P(N >= k)$], $ 1 - sum_(n=0)^(k-1) ((lambda T)^n e^(-lambda T)) / n! $, [chance $k$ or more arrive in T],
  [$P(T < t)$ \ $= P(T <= t)$], $ 1 - e^(-mu t) $, [chance a service (or gap) ends within $t$],
  [$P(T > t)$ \ $= P(T >= t)$], $ e^(-mu t) $, [chance it lasts longer than $t$],
  [$P(a < T <= b)$], $ e^(-mu a) - e^(-mu b) $, [chance it ends between $a$ and $b$],
  [mean, sd], $ 1 / mu $, [mean = sd; time already spent tells nothing (memoryless)],
)
#tip[*Counts vs. times:* for an exponential *time* T, $<$ and $<=$ give the same number (continuous). For a Poisson *count* N they differ: "more than k" sums up to $k$; "at least k" sums only up to $k - 1$. Same tails for any Poisson count, e.g. M/G/∞ with mean $lambda slash mu$ instead of $lambda T$.]
Poisson arrivals at rate λ ⇔ exponential inter-arrival times with mean $1 slash lambda$.
]

#card[A4 · Model identification flowchart][
Kendall notation: *arrivals / service / servers / capacity*. M = exponential (Poisson arrivals, "random", "memoryless"); D = deterministic (constant); G = general (any distribution, given by mean & st.dev.).
#v(2pt)
#let q(t) = box(width: 100%, fill: luma(240), inset: 2.5pt, radius: 1.5pt, t)
#let a(t) = box(width: 100%, fill: qcol.lighten(85%), inset: 2.5pt, radius: 1.5pt, text(weight: "bold", t))
#grid(columns: (1fr, auto, 0.62fr), column-gutter: 3pt, row-gutter: 2pt, align: horizon,
  q[① Unlimited servers? Nobody ever waits (self-service, outstanding orders in an (S−1,S) policy, "every arrival served immediately")], [*yes →*], a[M/G/∞],
  [#h(1em)↓ no], [], [],
  q[② Customers *turned away / lost* when full ("max K in system", "no more than 10 waiting", "limited space")], [*yes →*], a[M/M/1/K #linebreak() (c = 1)],
  [#h(1em)↓ no], [], [],
  q[③ More than one server sharing *one* line ("2 barbers", "3 tellers")], [*yes →*], a[M/M/c],
  [#h(1em)↓ no (single server)], [], [],
  q[④ Service time *constant* ("exactly", "fixed", "automated machine")], [*yes →*], a[M/D/1],
  [#h(1em)↓ no], [], [],
  q[⑤ Service time given by *mean + st. dev.* (or "not exponential", "uniform", "normal")], [*yes →*], a[M/G/1],
  [#h(1em)↓ no: exponential service], [], [],
  q[⑥ Plain single server, infinite line], [*→*], a[M/M/1],
)
#tip[Separate lines per server (each with $lambda slash c$) = $c$ independent M/M/1 queues, *not* M/M/c. One shared line is always at least as good.]
]

#card[A5 · M/M/1  (Poisson in, exponential service, 1 server, ∞ line)][
#ftab(
  [$rho$], $ lambda / mu $, [server busy $rho times 100$ % of the time; also the chance an arrival must wait],
  [$P_0$], $ 1 - rho $, [system empty $P_0 times 100$ % of the time],
  [$P_n$], $ rho^n (1 - rho) $, [exactly $n$ present $P_n times 100$ % of the time],
  [$P(n > k)$], $ rho^(k+1) $, [chance more than $k$ are in the system],
  [$P(n <= k)$], $ 1 - rho^(k+1) $, [chance at most $k$ are in the system (service level)],
  [$L$], $ lambda / (mu - lambda) $, [on average, $L$ customers are in the system],
  [$L_q$], $ lambda^2 / (mu(mu - lambda)) = rho^2 / (1 - rho) $, [on average, $L_q$ customers are waiting],
  [$W$], $ 1 / (mu - lambda) $, [a customer spends $W$ in total, on average],
  [$W_q$], $ lambda / (mu(mu - lambda)) $, [a customer waits $W_q$ before service, on average],
  [$P(W > t)$], $ e^(-(mu - lambda)t) $, [chance a customer spends more than $t$ in total],
  [$P(W_q > t)$], $ rho e^(-(mu - lambda)t) $, [chance a customer waits more than $t$ in line],
)
]

#card[A6 · M/M/1/K  (finite capacity K, including the one in service)][
#ftab(
  [$rho$], $ lambda / mu $, [can be ≥ 1: still stable, the excess is turned away],
  [$P_0$], $ (1 - rho) / (1 - rho^(K+1)) $, [system empty $P_0 times 100$ % of the time],
  [$P_n$], $ rho^n P_0, quad n = 0..K $, [exactly $n$ present $P_n times 100$ % of the time],
  [$P_K$], $ rho^K P_0 $, [system full $P_K times 100$ % of the time = share of arrivals turned away],
  [$lambda_e$], $ lambda (1 - P_K) $, [customers per time who actually get in],
  [lost], $ lambda P_K $, [customers turned away per time unit],
  [$L$], $ rho / (1 - rho) - ((K + 1) rho^(K+1)) / (1 - rho^(K+1)) $, [on average, $L$ customers are in the system],
  [$L_q$], $ rho^2 (1 - K rho^(K-1) + (K - 1) rho^K) / ((1 - rho)(1 - rho^(K+1))) $, [on average, $L_q$ are waiting (formula from the sheet)],
  [$L_q$], $ L - (1 - P_0) $, [same $L_q$, easier to compute],
  [$W$], $ L / lambda_e $, [time in system for those who get in (divide by $lambda_e$!)],
  [$W_q$], $ L_q / lambda_e $, [time in line for those who get in],
  [util.], $ 1 - P_0 = lambda_e / mu $, [server busy $(1 - P_0) times 100$ % of the time],
  [$rho = 1$], $ P_n = 1 / (K + 1), quad L = K / 2 $, [if $rho = 1$: every $n$ equally likely],
)
#tip[K = max *in system* (waiting + in service). "Turned away when more than 10 are waiting" → K = 11; "max 4 cars in line *including* the one at the window" → K = 4; "3 chairs, nobody enters when full" → K = 3.]
]

#card[A7 · M/M/c  (c identical servers, one shared line)][
#ftab(
  [$rho$], $ lambda / (c mu) $, [each server busy $rho times 100$ % of the time (need $rho < 1$)],
  [$r$], $ lambda / mu = c rho $, [on average, $r$ servers are busy at any given time],
  [$P_0$], $ [ sum_(n=0)^(c-1) (c rho)^n / n! + (c rho)^c / c! dot 1 / (1 - rho) ]^(-1) $, [all servers idle $P_0 times 100$ % of the time],
  [$P_n$], $ (lambda slash mu)^n / n! P_0 $, [exactly $n$ present, $n <= c$: nobody waiting],
  [$P_n$], $ (lambda slash mu)^n / (c! thin c^(n-c)) P_0 $, [exactly $n$ present, $n > c$: $n - c$ waiting],
  [$L_q$], $ (c^c rho^(c+1)) / (c! (1 - rho)^2) P_0 $, [on average, $L_q$ customers are waiting],
  [$W_q$], $ L_q / lambda $, [a customer waits $W_q$ in line, on average],
  [$W$], $ W_q + 1 / mu $, [a customer spends $W$ in total, on average],
  [$L$], $ lambda W = L_q + lambda / mu $, [on average, $L$ customers are in the system],
  [P(wait)], $ P(n >= c) = (c rho)^c / (c! (1 - rho)) P_0 $, [chance an arrival finds all servers busy and has to wait],
  [c = 2], $ P_0 = (1 - rho) / (1 + rho) $, [shortcut for $c = 2$],
  [c = 2], $ L_q = (2 rho^3) / (1 - rho^2) $, [shortcut for $c = 2$],
  [c = 3], $ P_0^(-1) = 1 + 3 rho + 4.5 rho^2 + (4.5 rho^3) / (1 - rho) $, [shortcut for $c = 3$],
)
]



#card[A8 · M/G/1, M/D/1  (Pollaczek–Khintchine)][
#ftab(
  [$rho$], $ lambda / mu $, [server busy $rho times 100$ % of the time],
  [$sigma^2$], $ "sd"^2 $, [spread of service time (sd², same time unit!)],
  [$L_q$], $ (lambda^2 sigma^2 + rho^2) / (2(1 - rho)) $, [on average, $L_q$ are waiting (any service distribution)],
  [$L_q$], $ rho^2 / (2(1 - rho)) $, [constant service: half the M/M/1 line],
  [$L$], $ L_q + rho $, [on average, $L$ customers are in the system],
  [$W_q$], $ L_q / lambda $, [a customer waits $W_q$ in line, on average],
  [$W$], $ W_q + 1 / mu $, [a customer spends $W$ in total, on average],
  [$P_0$], $ 1 - rho $, [server idle $P_0 times 100$ % of the time],
)
#tip[$sigma$ in the *same time unit* as $1 slash lambda$: σ = 2 min with λ per hour → σ = 2/60 h. Exponential service has $sigma = 1 slash mu$ (gives back M/M/1).]
]

#card[A9 · M/G/∞  (unlimited servers, nobody waits)][
#ftab(
  [$P_n$], $ (e^(-lambda slash mu) (lambda slash mu)^n) / n! $, [chance exactly $n$ are in service (Poisson, mean $lambda slash mu$)],
  [$L$], $ lambda / mu $, [on average, $L$ customers are in service],
  [$L_q, W_q$], $ L_q = W_q = 0 $, [nobody ever waits],
  [$W$], $ 1 / mu $, [time in system = service time only],
)
]


#card[A10 · "They ask X → use Y"][
#ftab(
  [% idle], $ P_0 $, [share of time with nobody in the system],
  [% busy], $ rho quad ("/K": 1 - P_0) $, [share of time a server is working],
  [P(≤ k)], $ sum_(n=0)^k P_n quad ("M/M/1": 1 - rho^(k+1)) $, [service level: chance at most $k$ are present],
  [P(wait)], $ rho quad ("M/M/c": P(n >= c)) $, [chance an arriving customer has to wait],
  [P(queue)], $ 1 - P_0 - P_1 $, [chance at least one person is waiting (M/M/1)],
  [revenue], $ lambda_e times "value" $, [money per time = customers served × value],
  [P(full)], $ P_K $, [share of time the system is full],
  [lost/h], $ lambda P_K $, [customers lost per hour],
  [P(line > t)], $ rho e^(-(mu - lambda)t) $, [chance of waiting in line longer than $t$ (M/M/1)],
  [μ needed], $ mu >= lambda / (1 - alpha)^(1 slash (k+1)) $, [minimum service rate for service level $alpha$],
  [TC], $ "TC" = C_s c + C_w L $, [total cost per hour; use $C_w L_q$ if only line time costs],
  [best c], $ min_c "TC"(c) $, [try $c = 1, 2, ...$ and stop when TC rises],
  [wait cost], $ C_w lambda W = C_w L $, [cost per hour of customers' time in the system],
)
]


#card[A11 · Other patterns from the problem set][
- *Stations in series* (all exponential): analyse each station on its own with the *same λ*; total time = sum. P14: engine M/M/3 ($W_q$ = 8.2 min) + tires M/M/1 (9 min) = 17 min in line.
- *Splitting traffic:* a fraction $f$ goes to queue 1 → $lambda_1 = f lambda$, $lambda_2 = (1 - f) lambda$ (still Poisson). P18: 40 % stickers → M/D/1 ($lambda = 28$, $mu = 720$/h); rest M/M/1 ($lambda = 42$, $mu = 90$).
- *Pooling:* one shared M/M/2 line beats two M/M/1 lines *at equal μ*. If pooling slows service, recompute: P11 pooled W = 6.66 min > 6 min → keep separate.
- *Only averages given* (no distributions): use Little's law only. P4: $W = 10$, $1 slash mu = 4$ → $W_q = 6$ min, $L_q = 0.5 dot 6 = 3$, $L = 5$.
- *M/G/∞ in disguise:* open positions being refilled ($lambda$ = quits/month, $1 slash mu$ = time to fill, search starts at once) → \# unfilled ~ Poisson($lambda slash mu$); $P(N > 15) = 1 - sum_(n=0)^15 P_n$; headcount for 100 working on avg $= 100 + lambda slash mu$.
- *Two-sided matching* (taxis ↔ passengers): state = taxis − passengers; draw the birth–death diagram → it is an M/M/1 (or /K) with shifted states (P8).
- *Faster equipment = constant time* → switch M/M/1 → M/D/1 and compare cost: $"TC" = "equipment" + C_w lambda W_q$ (P16 radar).
- *Sensitivity:* solve for the waiting cost at which two options tie (P15: assistant pays off if loss ≥ \$3/h).
]

#card[A12 · Slide examples: key answers][
- *Auto XYZ (M/M/1):* λ 15, μ 20/h → ρ .75, $L_q$ 2.25, $W_q$ 9 min. P(≤ 3 trucks) $= 1 - rho^4 = .684$; 95 % needs ρ ≤ .473 → μ ≥ 31.7/h. P($W_q$ > 12 min) $= .75 e^(-5 dot 0.2) = .276$ → demurrage $15 dot .276 dot 2$/h.
- *Caricature (M/M/1/K, K = 11):* μ 12, λ 20 → $P_K$ = .401, turned away 8/h, $lambda_e$ 11.98, L 9.53, $L_q$ 8.53, W 48 min; K = 21 → $P_K$ ≈ .400 (space isn't the bottleneck).
- *Barbershop:* μ 2.4/h; λ 1.2 → 1.714: $W$ 50 → 87.5 min. M/M/2: ρ .357, $P_0$ .474, $L_q$ .104, $W_q$ 3.6 min.
- *M/G/1:* λ 10/h, mean 4 min, sd 2 min → $L_q$ = .833 (M/M/1 1.333, M/D/1 .667).
]

#sec([PART B · DECISION ANALYSIS], dcol)

#card(col: dcol)[B1 · Criteria on a payoff table (rows = decisions, columns = states)][
*Legend:* $a$ = action / decision (a *row* of the payoff table), $s$ = state of nature (a *column*), $p(s)$ = probability of that state, $"payoff"(a, s)$ = the cell.
*Example for every row (oil):* Drill = 600 if Wet / −200 if Dry; Don't = 0 / 0; $p("Wet") = 0.4$, $p("Dry") = 0.6$.

#let cU = rgb("#d6e6fb")   // input cell picked by the rule
#let cC = rgb("#fff1b8")   // computed cell
#let cW = rgb("#bfe8c6")   // chosen (winning) cell
#let sw(c) = box(width: 7pt, height: 6pt, fill: c, stroke: 0.3pt + luma(150), baseline: 1pt)
#text(6.4pt)[#sw(cU) value picked by the rule #h(6pt) #sw(cC) computed #h(6pt) #sw(cW) chosen decision]
// mini table: hdr = column names, rows = arrays, used = (x, y) cells to tint blue,
// last column is computed (yellow); `win` = row index (0-based) that is chosen
#let mt(hdr, rows, used: (), win: 0, extra: ()) = {
  let n = hdr.len()
  text(6.3pt, table(
    columns: (auto,) + (1fr,) * (n - 2) + (1.7fr,),
    align: center + horizon,
    inset: (x: 2pt, y: 2.2pt),
    stroke: 0.3pt + luma(170),
    fill: (x, y) => {
      if y == 0 or x == 0 { luma(240) }
      else if y - 1 == win and x == n - 1 { cW }
      else if x == n - 1 and y <= rows.len() { cC }
      else if used.contains((x, y)) { cU }
      else { none }
    },
    ..hdr.map(h => [*#h*]),
    ..rows.flatten(),
    ..extra,
  ))
}
#let crit(name, f, meaning, tbl) = grid(columns: (0.8fr, 1.3fr), column-gutter: 5pt, align: horizon,
  block[#text(weight: "bold", name) #h(3pt) #text(fill: luma(90), meaning) #v(-2pt) #f], tbl)
#let sep = line(length: 100%, stroke: 0.3pt + luma(210))
#v(2pt)
#crit([Maximax], $ max_a max_s "payoff"(a, s) $, [optimist: best of the best cases],
  mt(([], [Wet], [Dry], [row max]), (([Drill], [600], [−200], [600]), ([Don't], [0], [0], [0])), used: ((1, 1), (1, 2)), win: 0))
#sep
#crit([Maximin], $ max_a min_s "payoff"(a, s) $, [pessimist: best of the worst cases],
  mt(([], [Wet], [Dry], [row min]), (([Drill], [600], [−200], [−200]), ([Don't], [0], [0], [0])), used: ((2, 1), (1, 2)), win: 1))
#sep
#crit([Minimax regret], $ min_a max_s [("col. max")_s - "payoff"(a, s)] $, [regret = col. max − payoff; smallest worst regret],
  mt(([regret], [Wet], [Dry], [max regret]), (([Drill], [600−600 = 0], [0 − (−200) = 200], [200]), ([Don't], [600−0 = 600], [0−0 = 0], [600])), used: ((2, 1), (1, 2)), win: 0,
     extra: (table.cell(fill: luma(240))[col. max], [600], [0], [])))
#sep
#crit([Laplace], $ max_a 1 / n sum_s "payoff"(a, s) $, [equally likely: plain average of the row],
  mt(([], [Wet], [Dry], [average]), (([Drill], [600], [−200], [(600 − 200)/2 = 200]), ([Don't], [0], [0], [0])), win: 0))
#sep
#crit([EMV (Bayes)], $ max_a sum_s p(s) "payoff"(a, s) $, [probability-weighted average],
  mt(([], [Wet], [Dry], [EMV]), (([Drill], [600], [−200], [0.4·600 + 0.6·(−200) = 120]), ([Don't], [0], [0], [0])), win: 0,
     extra: (table.cell(fill: luma(240))[$p$], [0.4], [0.6], [])))
]

#card(col: dcol)[B2 · Building & solving a decision tree (step by step)][
+ *Timeline first:* list decisions and uncertainties in the order they happen. Ask "what do I know when I make this decision?". Info (tests, surveys, fairs) comes *before* the decision it informs.
+ *Draw left → right:* #box(rect(width: 6pt, height: 6pt, fill: rgb("#dbe7f7"), stroke: 0.6pt)) = decision (you choose), #box(circle(radius: 3pt, fill: rgb("#f7e3db"), stroke: 0.6pt)) = chance (nature chooses), end of branch = payoff.
+ *Probabilities on every chance branch*; they must sum to 1 at each node and be *conditional on everything to their left* (after a test result → use *posteriors*, B3).
+ *Payoffs at the ends* = net outcome of the whole path (revenue − all costs on that path: test fee, investment, ...). Either put costs at the ends *or* on branches, never both.
+ *Fold back right → left:* chance node → $sum p dot v$ (EMV); decision node → best branch (max profit / min cost); mark rejected branches with //.
+ *State the policy:* complete strategy ("Do the test; if Good drill, if Bad don't") + its EMV.
]

#card(col: dcol)[B3 · Bayes' revision (prior → posterior)][
$S_i$ = state of nature $i$ (e.g. Wet/Dry), $R_j$ = test result $j$ (e.g. Good/Bad). Given: priors $P(S_i)$ and test reliability (likelihoods) $P(R_j | S_i)$. The tree needs $P(R_j)$ and $P(S_i | R_j)$.
#ftab(
  [joint], $ P(R_j inter S_i) = P(R_j | S_i) P(S_i) $, [likelihood × prior],
  [marginal], $ P(R_j) = sum_i P(R_j | S_i) P(S_i) $, [prob. of test result],
  [posterior], $ P(S_i | R_j) = P(R_j inter S_i) / P(R_j) $, [joint / marginal],
  [check], $ sum_j P(R_j) P(S_i | R_j) = P(S_i) $, [gives back the prior],
  [indep.], $ P(A inter B) = P(A) P(B) $, [then $P(A | B) = P(A)$],
)
*Table method* (oil: P(G | W) = 3/4, P(B | D) = 2/3, P(W) = 0.4):
#table(columns: 6, align: center,
  [], [prior], [P(G|·)], [P(B|·)], [joint G], [joint B],
  [Wet], [0.4], [3/4], [1/4], [0.30], [0.10],
  [Dry], [0.6], [1/3], [2/3], [0.20], [0.40],
  [], [], [], [*marginal*], [P(G) = 0.5], [P(B) = 0.5],
)
Posteriors: $P(W|G) = 0.3 slash 0.5 = 0.6$, $P(D|G) = 0.4$, $P(W|B) = 0.2$, $P(D|B) = 0.8$.
#tip["Complement" first: P(G|W) = 3/4 ⇒ P(B|W) = 1/4. Likelihoods sum to 1 *down a state*, posteriors sum to 1 *across a result*.]
]

#card(col: dcol)[B4 · Value of information (worked on the oil example)][
*Legend:* $a$ = action (row), $s$ = state of nature (column), $p(s)$ = its probability, $R_j$ = test result (Good / Bad), $"EMV"(a | R_j)$ = EMV using the posteriors after result $R_j$ (from B3).
*Same example as B1:* Drill = 600 if Wet / −200 if Dry; Don't = 0 / 0; $p("Wet") = 0.4$, $p("Dry") = 0.6$. Test: $P(G) = P(B) = 0.5$, $P(W | G) = 0.6$, $P(W | B) = 0.2$.

#let cU = rgb("#d6e6fb")
#let cC = rgb("#fff1b8")
#let cW = rgb("#bfe8c6")
#let hd = luma(240)
#let sw(c) = box(width: 7pt, height: 6pt, fill: c, stroke: 0.3pt + luma(150), baseline: 1pt)
#text(6.4pt)[#sw(cU) value picked #h(6pt) #sw(cC) computed #h(6pt) #sw(cW) result]
#let tb(cols, fills, ..cells) = text(6.3pt, table(columns: cols, align: center + horizon,
  inset: (x: 2pt, y: 2.2pt), stroke: 0.3pt + luma(170), fill: fills, ..cells))
#let row(name, story, f, tbl) = grid(columns: (0.8fr, 1.3fr), column-gutter: 5pt, align: horizon,
  block[#text(weight: "bold", name) #h(3pt) #text(fill: luma(90), story) #v(-2pt) #f], tbl)
#let sep = line(length: 100%, stroke: 0.3pt + luma(210))
#v(2pt)
// 1. EVwoI
#row([EVwoI], [decide blind: choose first, then nature plays], $ max_a "EMV"(a) $,
  tb((auto, 1fr, 1fr, 1.7fr), (x, y) => if x == 0 or y == 0 { hd } else if x == 3 and y == 1 { cW } else if x == 3 { cC },
    [], [*Wet*], [*Dry*], [*EMV*],
    [Drill], [600], [−200], [0.4·600 + 0.6·(−200) = *120*],
    [Don't], [0], [0], [0]))
#sep
// 2. EVwPI
#row([EVwPI], [an oracle tells you the state first, then you choose], $ sum_s p(s) max_a "payoff"(a, s) $,
  tb((auto, 1fr, 1fr, 1.7fr), (x, y) => if x == 0 or y == 0 { hd } else if (x, y) == (1, 1) or (x, y) == (2, 2) { cU } else if y == 3 and x < 3 { cC } else if (x, y) == (3, 4) { cW },
    [], [*Wet*], [*Dry*], [],
    [Drill], [600], [−200], [],
    [Don't], [0], [0], [],
    [best], [600 (Drill)], [0 (Don't)], [],
    [$p$], [0.4], [0.6], [0.4·600 + 0.6·0 = *240*]))
#sep
// 3. EVPI
#row([EVPI], [the most *any* information could be worth], $ "EVwPI" - "EVwoI" $,
  tb((1fr,), (x, y) => cW, [240 − 120 = *120*]))
#sep
// 4. EVwSI
#row([EVwSI], [a test says Good / Bad first, then you choose], $ sum_j P(R_j) max_a "EMV"(a | R_j) $,
  tb((auto, auto, 1.6fr, 0.6fr, 0.9fr), (x, y) => if x == 0 or y == 0 { hd } else if x == 2 { cC } else if x == 4 and y <= 2 { cU } else if (x, y) == (4, 3) { cW },
    [result], [$P(R)$], [EMV(Drill | R)], [Don't], [best],
    [Good], [0.5], [0.6·600 + 0.4·(−200) = 280], [0], [280 Drill],
    [Bad], [0.5], [0.2·600 + 0.8·(−200) = −40], [0], [0 Don't],
    table.cell(colspan: 4, align: right)[$0.5 dot 280 + 0.5 dot 0 =$], [*140*]))
#sep
// 5. EVSI + efficiency
#row([EVSI, efficiency], [what the test adds; max price to pay for it], $ "EVwSI" - "EVwoI", quad "EVSI" / "EVPI" $,
  tb((1fr, 1fr), (x, y) => cW, [EVSI = 140 − 120 = *20*], [eff. = 20 / 120 = *17 %*]))

#tip[*Why info has value: it makes you switch.* Perfect info: you switch to Don't when Dry, avoiding −200 with p 0.6 → $0.6 dot 200 = 120$ = EVPI. Test: you switch to Don't when Bad, avoiding −40 with p 0.5 → $0.5 dot 40 = 20$ = EVSI. If no result ever changes your choice, the info is worth 0.]
#text(6.6pt)[*Timeline:* no info = decide → nature · perfect = nature revealed → decide · test = result → decide → nature.]
- Use payoffs *before* the test cost; do the test iff EVSI > its cost. Always $0 <= "EVSI" <= "EVPI"$.
- Telemore (Quiz '25): "twice as likely to succeed" → 2/3; EMV 400k, EVPI 600k, EVSI 220k < survey 300k → *don't survey*.
]

#card(col: dcol)[B5 · Worked tree 1: oil drilling with seismic test (cost 30, assumed)][
Payoffs net of test cost. Posteriors from B3. Green = folded-back EMV.
#v(2pt)
#block(width: 100%, height: 158pt, {
  // endpoints
  let xe = 220pt
  // root
  dnode(8pt, 92pt); val(8pt, 92pt, [110→*120*])
  // Test chance
  edge(12pt, 92pt, 56pt, 54pt, lab: [Test −30])
  cnode(60pt, 54pt); val(60pt, 54pt, [110])
  edge(64pt, 54pt, 116pt, 28pt, lab: [G 0.5])
  edge(64pt, 54pt, 116pt, 80pt, lab: [B 0.5], below: true)
  // Good decision
  dnode(120pt, 28pt); val(120pt, 28pt, [250])
  edge(124pt, 28pt, 171pt, 16pt, lab: [Drill])
  edge(124pt, 28pt, xe, 40pt, lab: [Don't], below: true); cut(200pt, 37.5pt)
  cnode(175pt, 16pt); val(175pt, 16pt, [250])
  edge(179pt, 16pt, xe, 6pt, lab: [W 0.6]); edge(179pt, 16pt, xe, 24pt, lab: [D 0.4], below: true)
  pay(xe, 6pt, [570]); pay(xe, 24pt, [−230]); pay(xe, 40pt, [−30])
  // Bad decision
  dnode(120pt, 80pt); val(120pt, 80pt, [−30])
  edge(124pt, 80pt, 171pt, 68pt, lab: [Drill]); cut(150pt, 73pt)
  edge(124pt, 80pt, xe, 92pt, lab: [Don't], below: true)
  cnode(175pt, 68pt); val(175pt, 68pt, [−70])
  edge(179pt, 68pt, xe, 58pt, lab: [W 0.2]); edge(179pt, 68pt, xe, 76pt, lab: [D 0.8], below: true)
  pay(xe, 58pt, [570]); pay(xe, 76pt, [−230]); pay(xe, 92pt, [−30])
  // No test
  edge(12pt, 92pt, 116pt, 132pt, lab: [No test], below: true)
  dnode(120pt, 132pt); val(120pt, 132pt, [120])
  edge(124pt, 132pt, 171pt, 122pt, lab: [Drill])
  edge(124pt, 132pt, xe, 148pt, lab: [Don't], below: true); cut(200pt, 145pt)
  cnode(175pt, 122pt); val(175pt, 122pt, [120])
  edge(179pt, 122pt, xe, 112pt, lab: [W 0.4]); edge(179pt, 122pt, xe, 130pt, lab: [D 0.6], below: true)
  pay(xe, 112pt, [600]); pay(xe, 130pt, [−200]); pay(xe, 148pt, [0])
})
Test branch: $0.5 dot 250 + 0.5 dot (-30) = 110 < 120$ → *don't test, drill, EMV = 120*. Same conclusion as EVSI = 20 < 30. If the test cost < 20 → test, then drill only if Good.
]

#card(col: dcol)[B6 · Worked example 2: EVPI & EVSI (course Exercise 4)][
A: +100 (p = 0.6) / −40 (0.4) → EMV 44. B: +50 (0.5) / +60 (0.5) → EMV *55* → choose B (EVwoI = 55).
- *Perfect test on A's market:* Good (0.6) → A = 100; Bad (0.4) → B = 55. EVwPI $= 60 + 22 = 82$ → *EVPI = 27* (max to pay for the test).
- *Imperfect test:* P(+) = 0.6, P(Good | +) = 5/6, P(Bad | −) = 3/4 ⇒ P(Good | −) = 1/4.
  - "+": EMV(A) $= 5 slash 6 dot 100 - 1 slash 6 dot 40 = 76.7$ > 55 → A. "−": EMV(A) $= 25 - 30 = -5$ → B (55).
  - EVwSI $= 0.6 dot 76.7 + 0.4 dot 55 = 68$ → *EVSI = 13*; efficiency $13 slash 27 = 48%$.
]

#card(col: dcol)[B7 · Worked example 3: sequential decisions (DriveTek)][
Proposal costs 50, win p = 0.5, fee 250 paid on delivery. If won, choose approach (max 2 tries; a failed try is followed by mechanical):
- Mechanical: cost 120 (sure). Electronic: $50 + 0.5 dot 120 = 110$. Magnetic: $80 + 0.3 dot 120 = 116$. → *electronic* (min expected cost 110).
- Win value $= 250 - 110 = 140$. EMV(propose) $= 0.5 dot 140 + 0.5 dot 0 - 50 = 20 > 0$ → *prepare the proposal*, use electronic first.
Fold back the *later* decision first; it then becomes a single number in the earlier tree.
Pharma: biochem $0.7 dot 90 + 0.3 dot 50 - 10 = 68$; biogenetic $0.2 dot 200 - 20 = 20$ → biochem.
Juan Lee: Mary's firm offer 80 (p 0.6) beats fair EMV $0.1 dot 90 + 0.5 dot 70 + 0.4 dot 60 = 68$; wait EMV $= 0.6 dot 80 + 0.4 dot 68 = 75.2 > 72$ → reject A–Z, wait.
]

#card(col: dcol)[B8 · Utility & risk attitude][
*Legend:* $a$ = action, $s$ = state of nature, $p(s)$ = its probability, $x$ = a payoff amount.
#ftab(
  [anchors], $ U("best") = 1, quad U("worst") = 0 $, [scale the utility],
  [lottery], $ U(x) = p $, [indifferent: $x$ sure vs. best w.p. $p$],
  [exponential], $ U(x) = 1 - e^(-x slash R) $, [R = risk tolerance],
  [EU], $ "EU"(a) = sum_s p(s) U("payoff") $, [fold back; take max],
  [CE], $ U("CE") = "EU" $, [certainty equivalent],
  [premium], $ "EMV" - "CE" $, [> 0 ⇒ risk averse],
)
Concave $U$ = risk averse, linear = neutral, convex = risk seeking. Larger R → closer to neutral.
]

#card(col: dcol)[B9 · Extras seen in the exercises][
#ftab(
  [$pi(Q, D)$], $ p min(Q, D) + s (Q - D)^+ \ - c Q - g (D - Q)^+ $, [single-period payoff; $g$ = goodwill / shortage cost],
  [$C_u$], $ p - c $, [cost of 1 unit short],
  [$C_o$], $ c - s $, [cost of 1 unit over],
  [CR], $ "CR" = C_u / (C_u + C_o) $, [critical ratio],
  [$Q^*$], $ mu_D + z sigma_D "  with " Phi(z) = "CR" $, [optimal order, normal demand],
  [$L(z)$], $ phi(z) - z (1 - Phi(z)) $, [std. normal loss],
  [E[sales]], $ mu - sigma L(z) $, [expected units sold],
  [$E[pi]$], $ (p - s) E["sales"] - (c - s) Q $, [expected profit],
)
#block(width: 100%)[Common z values (CR → z): .50→0 · .60→0.25 · .67→0.44 · .75→0.67 · .80→0.84 · .85→1.04 · .90→1.28 · .95→1.645]
- *Loebuck milk* (p 12, c 10, s 2, g 4; D = 15 / 20 w.p. .45 / .55): Q = 15 → 30 / 10, EMV 19 (best); EVPI 16.5; EVSI 7.98.
- *Discretising a continuous prior* (Ex. 1): High = above $mu + sigma$, Low = below $mu - sigma$ → priors .1587 / .6827 / .1587.
- *Exponential timing risk* (Ex. 2, mean 1 day): P(≤ 1) = .632, P(1–2) = .233, P(> 2) = .135 → penalty $10(10 dot .233 + 15 dot .135) = 43.6$ → carrier 2 costs 283.6 < 300.
]


#card(col: dcol)[B10 · Hybrid: queue → probability → tree → PV (Hydra Pump case)][
+ *Queue gives an event probability.* M/M/1, $lambda = 10$/month, assembly 2 days → $mu = 15$/month, $rho = 2 slash 3$. P(unit waits ≥ 7 days = 7/30 month) $= rho e^(-mu(1 - rho)t) = 0.207$ → inspected & fixed (\$2,000).
+ *Normal gives the other probability.* Leak ~ N(3.75, 1); defective if > 4.5 → $z = 0.75$, P = 0.2266 → cost \$2,500 (repair + rebate).
+ *Tree per unit:* $0.207 dot 2000 + 0.793 dot 0.2266 dot 2500 = 863$ → × 10 units = \$8,632/month.
+ *PV of a perpetual monthly cost* $= "cost" slash i$ ($i$ = 1 %/month) + investment. Status quo 863k; P1 (σ → 0.3, P(def) = 0.0062): 250k + 426k = *676k*; P2 ($mu = 30$, P(inspect) = 0.003): 500k + 571k = 1,071k → *choose P1*.
]

#tip[*Exam checklist:* units consistent · model named · stability checked · λ#sub[e] for /K · probabilities sum to 1 at each node · costs counted once · policy stated for every branch · EVSI compared with test cost.]
