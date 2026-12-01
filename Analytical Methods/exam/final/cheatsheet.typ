// #set document(title: "MZ 510 LP/IP cheatsheet")
#set page(paper: "a4", margin: (x: 1mm, y: 1mm), columns: 1)
// #set columns(gutter: 0.35cm)
#set text(size: 8pt, font: "Helvetica Neue")
// #set par(leading: 0.42em, spacing: 0.5em, justify: false)

Only:
- Decision trees
  - (1) Read problem, (2) make timeline, (3) draw tree
  - $P(A|B) arrow P(B|A)$ with $P(A|B) = P(A inter B) / P(B)$

- Queuing
  - M/M/1
  - M/M/1/K
  - M/M/C ($L_q$ table given ($lambda / mu$, $c$))
  - M/G/$infinity$
  - M/D/1
  - M/G/1

= Decision Analysis

*Payoff table*: rows = decision alternatives $a_i$, columns = states of nature $s_j$, cells = payoff $V_(i j)$ (profit; for *costs*, swap max ↔ min everywhere).

*Decision tree*: 
- #box(square(size: 0.7em)) decision node (you choose)
- #box(circle(radius: 0.35em)) chance node / event (nature chooses, branches carry probabilities)

Solve *right to left* (rollback): at a chance node take the EV of its branches; at a decision node keep the best branch.

== Decision criteria

#table(
  columns: 4,
  align: left + horizon,
  table.header([*Criterion*], [*Attitude*], [*For each alternative compute*], [*Pick*]),
  [Maximax], [optimist], [best payoff in the row], [max of those],
  [Maximin], [pessimist], [worst payoff in the row], [max of those],
  [Minimax regret], [avoid regret], [regret $R_(i j) = max_k V_(k j) - V_(i j)$ (column best − cell), then the max regret in the row], [min of those],
  [Equally likely (Laplace)], [no info on probabilities], [row average $1/n sum_j V_(i j)$], [max],
  [Expected value (EMV)], [probabilities $p_j$ known], [$"EV"(a_i) = sum_j p_j V_(i j)$], [max],
  [Expected opportunity loss], [probabilities known], [$"EOL"(a_i) = sum_j p_j R_(i j)$], [min (same choice as EMV)],
)

#grid(
  columns: 3,
  [
    *Maximin*

    Choose action with the largest guaranteed return

    $
      max_i min {r_(i j)}
    $

    #table(
      columns: 4,
      [], table.cell(colspan: 3, [Demand]),
      [], [6], [7], [8], [min],
      table.cell(rowspan: 3, [Order]),
      [6], [30], [30], [30], [30],
      [7], [10], [35], [35], [10],
      [8], [-10], [15], [40], [-10],
      [], [], [], [], [],
    )
  ],
  [
    *Maximax*

    Choose action with the largest possible return

    $
      max_i max {r_(i j)}
    $

    #table(
      columns: 4,
      [], table.cell(colspan: 3, [Demand]),
      [], [6], [7], [8], [max],
      table.cell(rowspan: 3, [Order]),
      [6], [30], [30], [30], [30],
      [7], [10], [35], [35], [35],
      [8], [-10], [15], [40], [40],
      [], [], [], [], [],
    )
  ],
  [
    *Minimax* (regret)

    Choose action minimizes the maximum possible regret

    $
      min_i max_j "regret"(i, j)
      "regret"(i, j) = max_k r_(k j) - r_(i j)
    $

    #table(
      columns: 4,
      [], table.cell(colspan: 3, [Demand]),
      [], [6], [7], [8], [max \ regret],
      table.cell(rowspan: 3, [Order]),
      [6], [30], [30], [30], [20],
      [7], [10], [35], [35], [20],
      [8], [-10], [15], [40], [40],
      [$max_i r_(i j)$], [30], [35], [40], [],
    )
  ],
  [
    *Expected Value*

    Choose action with the largest possible return

    $
      max_k r_(k j) - r_(i j)
    $

    #table(
      columns: 4,
      [], table.cell(colspan: 3, [Demand]),
      [], [6], [7], [8], [max],
      table.cell(rowspan: 3, [Order]),
      [6], [30], [30], [30], [30],
      [7], [10], [35], [35], [35],
      [8], [-10], [15], [40], [40],
      [], [], [], [], [],
    )
  ],
)




== Value of information

$
  "EVwPI" = sum_j p_j max_i V_(i j) quad "(best payoff in each column, weighted)" \
  "EVPI" = "EVwPI" - max_i "EV"(a_i) = min_i "EOL"(a_i) \
  "EVSI" = "EV with sample info" - "EV without it" quad quad "efficiency" = "EVSI" / "EVPI" \
$

Pay at most EVPI for perfect information, at most EVSI for a survey/test.

== Bayes

States of nature: $W$, $D$ (e.g. wet / dry). Survey result: $G$, $B$ (good / bad).

#table(
  columns: 2,
  align: center + horizon,
  [*Given*: priors], [$P(W)$, #h(0.5em) $P(D) = 1 - P(W)$],
  [*Given*: likelihoods (survey reliability)], [$P(G | W)$, #h(0.5em) $P(B | D)$],
)

$
  P(A | B) = P(A inter B) / P(B) quad quad
  P(A inter B) = P(A | B) P(B) = P(B | A) P(A)
$

If independent: $P(A inter B) = P(A) P(B)$, #h(0.5em) $P(A | B) = P(A)$

+ Complements: 

  $
    P(B | W) = 1 - P(G | W) quad quad quad P(G | D) = 1 - P(B | D)
  $

+ Joints: 

  $
    P(G inter W) = P(G | W) P(W) quad quad quad P(G inter D) = P(G | D) P(D)
  $

+ Marginals (total probability): 

  $
    P(G) = P(G inter W) + P(G inter D) quad quad quad P(B) = 1 - P(G)
  $

+ Posteriors: 

  $
    P(W | G) = P(G inter W) / P(G) quad quad quad P(D | G) = 1 - P(W | G)
  $

Bayes table (fill left to right; the column sums give $P(G)$ and $P(B)$):

#table(
  columns: 8,
  align: center + horizon,
  table.header([State], [Prior], [$P(G | dot)$], [$P(G inter dot)$], [$P(dot | G)$], [$P(B | dot)$], [$P(B inter dot)$], [$P(dot | B)$]),
  [$W$], [$P(W)$], [$P(G | W)$], [$P(G | W) P(W)$], [$ P(G inter W) / P(G) $], [$P(B | W)$], [$P(B | W) P(W)$], [$ P(B inter W) / P(B) $],
  [$D$], [$P(D)$], [$P(G | D)$], [$P(G | D) P(D)$], [$ P(G inter D) / P(G) $], [$P(B | D)$], [$P(B | D) P(D)$], [$ P(B inter D) / P(B) $],
  [Σ], [$1$], [], [$P(G)$], [$1$], [], [$P(B)$], [$1$],
)

*Tree with a survey*: #box(square(size: 0.7em)) survey? → #box(circle(radius: 0.35em)) result $G$ / $B$ (probabilities $P(G)$, $P(B)$) → #box(square(size: 0.7em)) decision → #box(circle(radius: 0.35em)) state $W$ / $D$ using the *posteriors* $P(dot | G)$ or $P(dot | B)$. \
Without the survey, the state branches use the *priors*. Subtract the survey cost from the payoffs on the survey branch.


= Queuing Theory

- M servers M queues
- M servers, 1 queue

- $s = 1$: Single server lines
- $s > 1$: multiple server lines

- $mu$: service rate (number of customers served by a server)
  - $1 / mu$: average service time

Steady state:
- rate of entry (inflow) = rate of exit (outflow)

If customer arrivals follow *Poisson* with mean rate $lambda$, their interarrival times are *exponentially* distributed with mean $1 / lambda$

Multichannel, single phase system steady state:
$
  lambda_e < s mu
$

#table(
  columns: 2,
  [Jockeying], [moving from line to line hoping to reduce waiting time],
  [Balking], [refusing to enter the system because the lines are too long],
  [Reneging], [Leaving system without receiving service after joining a line because the wait has been too long],
  [Preemption], [displacing a customer being served by a more important customer],
  [Resume], [continue processing the job from where it was left],
  [], [],
)

#align(center, grid(
  columns: 7,
  column-gutter: 0.6em,
  row-gutter: 0.5em,
  align: center + horizon,
  text(12pt)[$M$], text(12pt)[$slash$], text(12pt)[$M$], text(12pt)[$slash$], text(12pt)[$1$], text(12pt)[$slash$], text(12pt)[$K$],
  [$arrow.t$], [], [$arrow.t$], [], [$arrow.t$], [], [$arrow.t$],
  [interarrival \ times], [], [service \ times], [], [number of \ servers], [], [system capacity \ (omitted if $infinity$)],
))

- M: exponential distribution (Markovian)
- D: degenerate distribution (constant times)
- GI: general independent interarrival time (any distribution)
- G: general service time (any distribution)




#table(
  columns: 2,
  [M/M/1], [Poisson arrivals, exponential service, 1 server, unlimited queue. Stable only if $lambda < mu$],
  [M/M/1/K], [Like M/M/1 but at most $K$ customers in the system (queue + service); arrivals when full are lost. Stable for any $rho$ (even $rho >= 1$)],
  [M/M/C], [$C$ identical exponential servers sharing one queue. Stable only if $lambda < C mu$],
  [M/G/1], [Exponential arrivals, *any* service distribution with mean $1 / mu$ and variance $sigma^2$, 1 server],
  [M/D/1], [M/G/1 with constant service time ($sigma^2 = 0$). $L_q$ is half that of M/M/1],
  [M/G/$infinity$], [Infinitely many servers (self-service): nobody ever waits],
)

#table(
  columns: (auto, 2.6cm, 1fr, 1fr, 1.7fr, 1.7fr, 1fr, 1fr, 1fr),
  inset: 0.6em,
  align: left + horizon,
  table.header([], [], [General], [M/M/1], [M/M/1/K], [M/M/C], [M/G/1], [M/D/1], [M/G/$infinity$],),
  [$lambda$], [arrival rate (customers per time unit)],
    [$1 / lambda$ = avg. interarrival time], [$lambda$], [$lambda$], [$lambda$], [$lambda$], [$lambda$], [$lambda$],
  [$lambda_e$], [effective arrival rate (arrivals that actually enter the system)],
    [$lambda$, unless arrivals are turned away], [$lambda$], [$lambda (1 - P_K)$], [$lambda$], [$lambda$], [$lambda$], [$lambda$],
  [$mu$], [service rate (customers per time unit, per server)],
    [$1 / mu$ = avg. service time], [$mu$], [$mu$], [$mu$ (per server)], [$1 / mu$ = expected service time], [$1 / mu$ = constant service time], [$mu$],
  [$sigma^2$], [variance of the service time],
    [], [$1 / mu^2$ (exponential)], [$1 / mu^2$ (exponential)], [$1 / mu^2$ (exponential)], [$sigma^2$ (any)], [$0$ (constant)], [$sigma^2$ (any)],
  [$C$], [number of servers ($s$ in some texts)],
    [], [$1$], [$1$], [$C$], [$1$], [$1$], [$infinity$],
  [$K$], [system capacity: max. customers in the system (queue + service)],
    [], [$infinity$], [$K$], [$infinity$], [$infinity$], [$infinity$], [$infinity$],
  [$L_q$], [average number of customers in the queue],
    [$lambda_e W_q$], [$lambda^2 / (mu (mu - lambda))$], [$rho^2 dot$ \ $(1 - K rho^(K-1) + (K - 1) rho^K) / ((1 - rho) [1 - rho^(K+1)])$], [$(C^C rho^(C+1)) / (C! (1 - rho)^2) P_0$], [$(lambda^2 sigma^2 + rho^2) / (2 (1 - rho))$], [$rho^2 / (2 (1 - rho))$], [$0$],
  [$L$], [average number of customers in the system],
    [$lambda_e W$], [$lambda / (mu - lambda)$], [$L_q + (1 - P_0)$ \ ($rho = 1$: $K / 2$)], [$L_q + lambda / mu$], [$L_q + rho$], [$L_q + rho$], [$lambda / mu$],
  [$W_q$], [average waiting time in queue],
    [$L_q / lambda_e$], [$lambda / (mu (mu - lambda))$], [$L_q / lambda_e$], [$L_q / lambda$], [$L_q / lambda$], [$L_q / lambda$], [$0$],
  [$W$], [average waiting time in the system (waiting + service)],
    [$W_q + 1 / mu$], [$1 / (mu - lambda)$], [$W_q + 1 / mu$], [$W_q + 1 / mu$], [$W_q + 1 / mu$], [$W_q + 1 / mu$], [$1 / mu$],
  [$rho$], [system utilization (fraction of time a server is busy)],
    [$lambda_e / (C mu)$], [$lambda / mu$], [$lambda / mu$], [$lambda / (C mu)$], [$lambda / mu$], [$lambda / mu$], [—],
  [$P_0$], [probability of having 0 customers in the system at any point in time],
    [], [$1 - lambda / mu$], [$(1 - rho) / (1 - rho^(K+1))$], [$1 / P_0 = sum_(n=0)^(C-1) (C rho)^n / n!$ \ $+ (C rho)^C / (C! (1 - rho))$ ], [$1 - rho$], [$1 - rho$], [$e^(-lambda / mu)$],
  [$P_n$], [probability of having $n$ customers in the system at any point in time],
    [], [$(lambda / mu)^n P_0$], [$rho^n [(1 - rho) / (1 - rho^(K+1))]$ \ ($n <= K$) \ ($rho = 1$: $1 / (K + 1)$)], [$n <= C$: $1 / n! (lambda / mu)^n P_0$ \ $n > C$: $1 / (C! C^(n-C)) (lambda / mu)^n P_0$], [—], [—], [$(e^(-lambda / mu) (lambda / mu)^n) / n!$],
  [$P_K$], [probability the system is full ($P_n$ at $n = K$): an arriving customer is turned away],
    [], [$0$], [$rho^K [(1 - rho) / (1 - rho^(K+1))]$ \ ($rho = 1$: $1 / (K + 1)$)], [$0$], [$0$], [$0$], [$0$],
)

If you know *one* of $L$, $W$, $L_q$ or $W_q$, you can find the other 3 (Little's Law)

== M/M/1

$t$: any length of time, in the same time units as $lambda$ and $mu$

$
  P(W_q >= t) = rho e^(-mu (1 - rho) t) \
  P(W >= t) = e^(-mu (1 - rho) t) \
$

== Example

P(Good) = 0.8
P(Bad) = 0.2
P(Defective|Good) = 0.1 -> P(NonDefective|Good) = 0.9
P(Defective|Bad) = 0.5 -> P(NonDefective|Bad) = 0.5

P(Good inter Defective) = P(Defective|Good) P(Good) = 0.1 (0.8) = 0.08
P(Bad inter Defective) = P(Defective | Bad) P(Bad) = 0.5 (0.2) = 0.1

P(Defective) = P(Good inter Defective) + P(Bad inter Defective) = 0.18

P(Good inter NonDefective) = P(NonDefective|Good) P(Good) = 0.9 (0.8) = 0.72
P(Bad inter NonDefective) = P(NonDefective | Bad) P(Bad) = 0.5 (0.2) = 0.1

P(NonDefective) = P(Good inter NonDefective) + P(Bad inter NonDefective) = 0.82

P(Good|Defective) = P(Good inter Defective) / P(Defective) = 0.08 / 0.18 = 4/9
P(Good|NonDefective) = P(Good inter NonDefective) / P(NonDefective) = 0.72 / 0.82

- send
  - good (0.8) - 1000
  - bad (0.2) - 4000
- rework - 1000 + 1000
- test
  - defective (0.18)
    - send it
      - good
      - bad
    - rework
  - non defective (0.82)
    - send it
      - good
      - bad
    - rework


test
  (100\$)
  -> (0.1) 
  -> (0.9)

