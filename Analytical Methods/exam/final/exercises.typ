// ============================================================
//  MZ 510 · Practice exercises with full solutions
//  Queuing theory + Decision analysis
//  Compile: typst compile practice.typ
//  Sources: course slides, "Queueing Problems MZ 510" handout,
//  Quiz #3 (Fall 2023, Fall 2025), Hydra Pump case.
// ============================================================

#set page(paper: "a4", margin: (x: 18mm, y: 16mm),
  footer: context align(center, text(8pt, gray)[MZ 510 practice set · p. #counter(page).display()]))
#set text(size: 10pt, lang: "en")
#set par(justify: true, leading: 0.6em)
#set heading(numbering: none)
#set table(stroke: 0.4pt + luma(160), inset: (x: 5pt, y: 3.5pt))
#show math.equation.where(block: true): set block(above: 6pt, below: 6pt)

#let qcol = rgb("#1f5fa8")
#let dcol = rgb("#a8321f")
#let mcol = rgb("#6a3d9a")
#let ok = rgb("#1d7a3a")

#let pfx = state("pfx", "A")
#let qn = counter("q")
#let partbar(title, col, p) = {
  pagebreak(weak: true)
  pfx.update(p)
  qn.update(0)
  block(width: 100%, fill: col, inset: (x: 8pt, y: 6pt), radius: 2pt,
    text(white, weight: "bold", size: 13pt, title))
}

#let question(title, src: none, col: qcol, body) = {
  qn.step()
  v(6pt)
  block(width: 100%, breakable: false, fill: col.lighten(92%),
    stroke: (left: 3pt + col), inset: 8pt, radius: 2pt, {
      text(col, weight: "bold", size: 11pt)[Exercise #context [#pfx.get()#qn.display()] · #title]
      if src != none { h(1fr); text(8pt, gray)[#src] }
      v(2pt)
      body
    })
}

#let solution(body) = block(width: 100%, breakable: true, inset: (left: 8pt, top: 4pt, bottom: 4pt),
  stroke: (left: 1pt + luma(190)), {
    text(ok, weight: "bold")[Solution]
    v(1pt)
    body
  })

#let model(m) = box(fill: rgb("#fff6d6"), inset: (x: 4pt, y: 2pt), radius: 2pt)[*Model:* #m]
#let ans(x) = box(stroke: 0.7pt + ok, inset: (x: 3pt, y: 1.5pt), radius: 2pt, text(ok, weight: "bold", x))
#let note(x) = text(9pt, fill: luma(90))[_Note:_ #x]

#import "tree.typ": tree

// ============================================================
#align(center)[
  #text(17pt, weight: "bold")[MZ 510 · Practice Exercises with Solutions]\
  #text(11pt)[Queuing Theory · Decision Analysis · Mixed case]
]
#v(4pt)
*How to use.* Each exercise is followed straight away by its worked solution. Cover the solution, try the problem, then check. Notation follows the course formula sheet: $lambda$ (arrival rate), $lambda_e$ (effective arrival rate), $mu$ (service rate per server, mean service time $1 slash mu$), $c$ (servers), $rho = lambda_e slash (c mu)$, $L, L_q, W, W_q, P_n$. Decision trees use #box(rect(width: 7pt, height: 7pt, fill: rgb("#dbe7f7"), stroke: 0.6pt)) for decisions and #box(circle(radius: 3.5pt, fill: rgb("#f7e3db"), stroke: 0.6pt)) for chance nodes; green numbers are rolled-back values and #text(dcol, weight: "bold", "//") marks a branch that is cut (not chosen).

*Exam recipe (queuing).* (1) Put $lambda$ and $mu$ in the same time unit. (2) Name the model (M/M/1, M/M/1/K, M/M/c, M/G/1, M/D/1, M/G/$infinity$). (3) Check stability $lambda < c mu$ (not needed for /K and /$infinity$). (4) Get $L_q$ (or $L$) from the model formula. (5) Use Little's law for the rest: $W_q = L_q slash lambda_e$, $W = W_q + 1 slash mu$, $L = lambda_e W$.

*Exam recipe (decision analysis).* (1) Payoff table or tree, in time order from left to right. (2) Roll back from right to left: expected value at chance nodes, best branch at decision nodes. (3) EVPI $=$ EV with perfect information $-$ EV without information. (4) For imperfect information: likelihoods $P("signal" | "state")$ → joint → $P("signal")$ → posteriors by Bayes → new tree; EVSI $=$ EV with sample information $-$ EV without information (compare EVSI with the cost of the test).


#partbar([PART A · QUEUING THEORY], qcol, "A")

#question([Poisson arrivals and exponential service (Hank's Hardware)], src: [Slides])[
Customers arrive at Hank's Hardware according to a Poisson process; between 8:00 and 9:00 A.M. an average of 6 customers arrive.
(a) What is the probability that $k$ customers arrive between 8:00 and 8:30 ($k = 0, 1, 2, 3$)? What is the probability that more than 10 arrive? At least 2?
(b) The average service time is $1 slash mu = 4$ minutes, exponentially distributed. What is the probability that the next customer is served in less than 3 minutes?
]
#solution[
(a) Rate $lambda = 6$/h, period $T = 0.5$ h, so $lambda T = 3$. $P(N = k) = (lambda T)^k e^(-lambda T) slash k!$:
$ P(0) = e^(-3) = 0.0498, quad P(1) = 3 e^(-3) = 0.1494, quad P(2) = 0.2240, quad P(3) = 0.2240 $
$P(N > 10) = 1 - P(N <= 10) = 0.00029$ (Excel: `=1-POISSON(10,3,TRUE)`). $P(N >= 2) = 1 - P(0) - P(1) = #ans[0.8009]$.

(b) $mu = 15$/h $= 0.25$/min; service time $T tilde "Exp"(mu)$: $P(T < t) = 1 - e^(-mu t) = 1 - e^(-15 dot 0.05) = 1 - e^(-0.75) = #ans[0.5276]$ (with $t = 3$ min $= 0.05$ h).
]

#question([Little's law only (McBurger)], src: [Slides · Handout \#4])[
Customers arrive at McBurger at a rate of 30 per hour. The average time to take and deliver an order is 4 minutes. The average time a customer spends in line and being served is 10 minutes. Find the average time in line, the average number in line, and the average number in line and being served.
]
#solution[
No distribution is given, but Little's law holds for any stable queue. $lambda = 30$/h $= 0.5$/min, $W = 10$ min, $1 slash mu = 4$ min.
$ W_q = W - 1/mu = 10 - 4 = #ans[6 min], quad L_q = lambda W_q = 0.5 dot 6 = #ans[3], quad L = lambda W = 0.5 dot 10 = #ans[5] $
#note[A finite $W$ tells you the queue is stable.]
]

#question([Tony's Barbershop: M/M/1 then M/M/2], src: [Slides · Handout \#1])[
Arrivals are random (Poisson). The arrival rate used to be one customer every 50 minutes; after a newspaper article it is one every 35 minutes. Haircuts average 25 minutes and are exponentially distributed. Anthony may bring in his cousin Marvin, who cuts at the same rate.
(a) How much has service declined since the article (without Marvin)?
(b) How much improvement would customers see with a second barber?
]
#solution[
#model[M/M/1 (Poisson arrivals, exponential service, 1 server). $mu = 60 slash 25 = 2.4$/h.]

(a) *Before:* $lambda = 60 slash 50 = 1.2$/h, $rho = 0.5$. $L_q = lambda^2 slash (mu(mu - lambda)) = 1.44 slash (2.4 dot 1.2) = 0.5$, $L = 1$, $W_q = L_q slash lambda = 0.417$ h $= 25$ min, $W = 0.833$ h $= 50$ min.
*After:* $lambda = 60 slash 35 = 1.714$/h, $rho = 0.714$. $L_q = 1.714^2 slash (2.4 dot 0.686) = 1.786$, $L = 2.5$, $W_q = 1.042$ h $= 62.5$ min, $W = 1.458$ h $= 87.5$ min.
Customers now wait #ans[about 37.5 min more] in line (25 → 62.5 min); the line is 3.6 times longer.

(b) #model[M/M/c with $c = 2$, $lambda = 1.714$, $mu = 2.4$.] $rho = lambda slash (c mu) = 0.357$, $c rho = lambda slash mu = 0.714$.
$ P_0 = [1 + 0.714 + 0.714^2/(2!) dot 1/(1 - 0.357)]^(-1) = [1.714 + 0.397]^(-1) = 0.474 $
$ L_q = (c^c rho^(c+1))/(c! (1-rho)^2) P_0 = (4 dot 0.357^3)/(2 dot 0.643^2) dot 0.474 = 0.104 $
$W_q = L_q slash lambda = 0.061$ h $=$ #ans[3.7 min], $W = W_q + 1 slash mu = 0.478$ h $= 28.7$ min, $L = lambda W = 0.82$.
Waiting in line falls from 62.5 min to under 4 min: a large improvement.
]

#question([HD King drive-in: M/M/1/K], src: [Handout \#2])[
40 cars per hour arrive (exponential inter-arrival times). If 4 cars are in line (including the car at the window), an arriving car does not enter. Service takes 4 minutes on average (exponential).
(a) Average number of cars waiting (not counting the one at the window)?
(b) I have just joined the line. On average, how long until I get my food?
]
#solution[
#model[M/M/1/K with $K = 4$ (Poisson arrivals, exponential service, one window, at most 4 cars in the system).] $lambda = 40$/h, $mu = 60 slash 4 = 15$/h, $rho = lambda slash mu = 8 slash 3 = 2.667$ (fine: a /K queue is always stable).

(a) $ L_q = rho^2 [(1 - K rho^(K-1) + (K-1) rho^K)/((1-rho)(1 - rho^(K+1)))] = #ans[2.45 cars] $

(b) Only cars that get in count: $P_0 = (1-rho) slash (1 - rho^(K+1)) = 0.01245$, $P_4 = rho^4 P_0 = 0.630$,
$lambda_e = lambda (1 - P_K) = 40 (1 - 0.630) = 14.81$/h.
$W_q = L_q slash lambda_e = 2.45 slash 14.81 = 0.165$ h, $W = W_q + 1 slash mu = 0.165 + 0.067 = #ans[0.232 h ≈ 14 min]$. "Until I get my food" is time in system ($W$), not just $W_q$.
]

#question([Glenn-Mark parts counter: choosing $c$ by cost], src: [Handout \#3])[
Mechanics arrive at the parts counter at random (Poisson) at 40 per hour; a clerk fills requests at 20 per hour (exponential). A clerk costs \$6/h and a mechanic \$12/h. Infinite source. How many clerks minimize total cost?
]
#solution[
#model[M/M/c with $lambda = 40$, $mu = 20$, $lambda slash mu = 2$.] Stability needs $c mu > 40$, so $c >= 3$ ($c = 1, 2$ give an infinite queue and infinite cost).
Mechanics are idle while waiting *and* while being served, so cost/h $= 6c + 12 dot L = 6c + 12 lambda W$.

#align(center, table(columns: 6, align: center,
  [$c$], [$L_q$], [$W = L_q slash lambda + 1 slash mu$ (h)], [Clerks \$/h], [Mechanics \$/h], [Total \$/h],
  [3], [0.889], [0.0722], [18], [34.67], [52.67],
  [4], [0.174], [0.0543], [24], [26.09], [*50.09*],
  [5], [0.040], [0.0510], [30], [24.48], [54.48],
  [6], [0.009], [0.0502], [36], [24.11], [60.11],
))
Example for $c = 3$: $P_0 = [1 + 2 + 2 + 2^3/(3!) dot 1/(1 - 2 slash 3)]^(-1) = 1 slash 9$, $L_q = (27 (2 slash 3)^4)/(6 (1 slash 3)^2) dot 1/9 = 0.889$.
Hire #ans[$c^* = 4$ clerks]. Cost rises again for $c >= 5$.
]

#question([Auto XYZ truck dock: M/M/1 and service level], src: [Slides · Handout \#5])[
Trucks arrive at 15 per hour (Poisson) during a two-shift (16 h) day. The conveyor unloads one truck every 3 minutes on average (exponential).
(a) Utilization, average number of trucks waiting, average waiting time.
(b) Management wants at most 3 trucks in the system with 95% confidence. What is the present service level? What utilization, and what service rate, guarantee 95%?
(c) Speeding up the conveyor costs (per month, 20 working days): 2.8 min/truck \$1,200; 2.7 min \$1,700; 2.5 min \$2,300; 2.0 min \$3,300. A demurrage clause charges \$2 for every truck that waits more than 12 minutes in line. What do you recommend?
]
#solution[
#model[M/M/1, $lambda = 15$/h, $mu = 60 slash 3 = 20$/h.]

(a) $rho = 15 slash 20 = #ans[0.75]$; $L_q = rho^2 slash (1 - rho) = #ans[2.25 trucks]$; $W_q = L_q slash lambda = 0.15$ h $=$ #ans[9 min] ($W = 12$ min).

(b) $P(N <= 3) = P_0 + P_1 + P_2 + P_3 = (1-rho)(1 + rho + rho^2 + rho^3) = 1 - rho^4 = 1 - 0.75^4 = #ans[0.684]$, far below 95%.
Need $1 - rho^4 >= 0.95 arrow.r.double rho <= 0.05^(1 slash 4) = #ans[0.473]$, so $mu >= lambda slash 0.473 = #ans[31.7 trucks/h]$ (about 1.9 min per truck).

(c) $P(W_q > t) = rho e^(-mu (1 - rho) t)$ with $t = 12$ min $= 0.2$ h. Trucks per day $= 15 dot 16 = 240$. Daily cost $=$ monthly cost$slash 20 + 240 dot P(W_q > 0.2) dot 2$:
#align(center, table(columns: 6, align: center,
  [min/truck], [$mu$ (/h)], [$rho$], [$P(W_q > 12 "min")$], [Demurrage \$/day], [Total \$/day],
  [3.0], [20.0], [0.750], [0.276], [132.4], [*132.4*],
  [2.8], [21.4], [0.700], [0.194], [92.9], [152.9],
  [2.7], [22.2], [0.675], [0.159], [76.4], [161.4],
  [2.5], [24.0], [0.625], [0.103], [49.6], [164.6],
  [2.0], [30.0], [0.500], [0.025], [12.0], [177.0],
))
With a \$2 penalty, demurrage savings never cover the conveyor cost: #ans[keep the current conveyor]. None of the options reaches the 95% level of (b) ($rho <= 0.473$); the 2.0 min option comes closest ($rho = 0.5$, $P(N <= 3) = 1 - 0.5^4 = 0.94$).
#note[The handout only says "see the Excel file". The numbers above follow its formula (investment/20 $+ lambda dot P(W_q > 12 "min") dot 2 dot 16$).]
]

#question([Open positions: M/G/$infinity$], src: [Handout \#6])[
A department wants 100 positions filled. Employees leave at 3.4 per month (Poisson); filling a position takes 4 months on average (Weibull), and the search starts immediately.
(a) Probability that more than 15 positions are unfilled? (b) Average number of positions filled? (c) How many positions should the firm have so that 100 are working on average?
]
#solution[
#model[M/G/$infinity$: "arrivals" are vacancies (Poisson, $lambda = 3.4$/month), "service" is the search (general, $1 slash mu = 4$ months), every vacancy is searched at once (infinite servers).]
The number of open positions is Poisson with mean $lambda slash mu = 3.4 dot 4 = 13.6$.

(a) $P(N > 15) = 1 - sum_(n=0)^(15) e^(-13.6) 13.6^n slash n! = $ `1-POISSON(15,13.6,TRUE)` $= #ans[0.29]$.
(b) Filled on average $= 100 - 13.6 = #ans[86.4]$.
(c) Head count $= 100 + 13.6 approx #ans[114]$.
]

#question([New Jersey Shore caricaturist: M/M/1/K], src: [Slides · Handout \#7])[
A caricature takes about 5 minutes (exponential). People wait, but when more than 10 are waiting, new customers are turned away. At peak, 20 customers per hour arrive at random.
(a) Proportion of time the queue is at maximum capacity?
(b) How many customers are turned away per hour? Find $L, L_q, W, W_q$.
(c) If the waiting area were doubled, how would (a) change?
]
#solution[
#model[M/M/1/K with $K = 10 + 1 = 11$ (10 waiting plus the one being drawn).] $lambda = 20$/h, $mu = 12$/h, $rho = 20 slash 12 = 1.667$.

(a) $P_0 = (1 - rho)/(1 - rho^(K+1)) = 0.00145$, $P_K = rho^K P_0 = (1 - rho) rho^K slash (1 - rho^(K+1)) = #ans[0.40]$.

(b) Turned away $= lambda P_K = 20 dot 0.40 = #ans[8 per hour]$; $lambda_e = lambda(1 - P_K) = 12$/h (the artist is busy almost all the time, so $lambda_e approx mu$).
$ L = rho/(1-rho) - ((K+1) rho^(K+1))/(1 - rho^(K+1)) = 9.53, quad L_q = L - (1 - P_0) = 8.53 $
$W = L slash lambda_e = 0.795$ h $approx 48$ min, $W_q = W - 1 slash mu = 48 - 5 = 43$ min.

(c) $K = 21$: $P_(21) = 0.40$ again. Doubling the room #ans[does not help]: with $rho > 1$ the system is full almost all the time anyway; customers just wait longer ($W approx 1.6$ h).
]

#question([Taxi station: a disguised M/M/1], src: [Handout \#8])[
Taxis and passengers arrive at a taxi station by Poisson processes with rates 1 and 1.25 per minute. A taxi waits no matter how many taxis are in line; an arriving passenger waits only if 2 or fewer passengers are already waiting. Find (a) the mean number of taxis waiting, (b) the mean number of passengers waiting, (c) the number of passengers per hour who do not join because 3 were already waiting.
]
#solution[
Let the state be (taxis waiting) $-$ (passengers waiting): $-3, -2, -1, 0, 1, 2, dots$ A taxi moves the state up (rate 1), a passenger moves it down (rate 1.25); state $-3$ is the floor. This is the M/M/1 birth–death chain shifted by 3, with $rho = 1 slash 1.25 = 0.8$:
$ pi_i = (1 - rho) rho^(i+3), quad i = -3, -2, dots quad arrow.r.double quad pi_(-3) = 0.2, pi_(-2) = 0.16, pi_(-1) = 0.128 $
(a) $E["taxis"] = sum_(i>=1) i pi_i = rho^3 sum_(i>=1) i (1-rho) rho^i = rho^3 dot rho/(1-rho) = 0.512 dot 4 = #ans[2.05]$.
(b) $E["passengers"] = 3 pi_(-3) + 2 pi_(-2) + 1 pi_(-1) = 0.6 + 0.32 + 0.128 = #ans[1.05]$.
(c) Passengers arrive $1.25 dot 60 = 75$/h and balk in state $-3$: $75 dot 0.2 = #ans[15 per hour]$.
]

#question([Sea Bank drive-thru: M/G/1 with costs], src: [Handout \#9])[
Customers arrive at 10 per hour (Poisson) at a single drive-thru window. A less experienced teller serves in 4 min on average with standard deviation 1 min (\$6/h); an experienced teller also averages 4 min but with standard deviation 0.5 min (\$8/h). Each customer-minute waiting in line costs \$0.10. What should the manager do?
]
#solution[
#model[M/G/1 (service is not exponential, only mean and st. dev. are known).] $lambda = 10$/h, $1 slash mu = 4$ min $= 1 slash 15$ h, $rho = 2 slash 3$. Waiting cost $= \$0.10 dot 60 = \$6$ per customer-hour in line, so cost/h $= "wage" + 6 lambda W_q = "wage" + 6 L_q$.
$ L_q = (lambda^2 sigma^2 + rho^2)/(2(1-rho)) $
Less experienced, $sigma = 1 slash 60$ h: $L_q = (100 slash 3600 + 0.444)/(2 dot 1 slash 3) = 0.708$; cost $= 6 + 6(0.708) = \$10.25$/h.
Experienced, $sigma = 1 slash 120$ h: $L_q = (100 slash 14400 + 0.444)/(2 slash 3) = 0.677$; cost $= 8 + 6(0.677) = \$12.06$/h.
#ans[Hire the less experienced teller]: lower variance saves only \$0.19/h of waiting.
]

#question([CyberPay server: M/M/1 probabilities], src: [Handout \#10])[
Payment requests arrive as a Poisson process with mean 10/min; one request is processed at a time, with exponential processing time of mean 4 seconds.
(a) Probability of having a queue? (b) Average queue length? (c) Average time in the system? (d) Probability of more than 3 requests in the system? (e) Probability that a request waits more than 5 seconds in the queue?
]
#solution[
#model[M/M/1, $lambda = 10$/min, $mu = 60 slash 4 = 15$/min, $rho = 2 slash 3$.]
(a) A queue exists when $n >= 2$: $1 - P_0 - P_1 = 1 - 1 slash 3 - 2 slash 9 = #ans[0.444]$ ($P_n = rho^n P_0$, $P_0 = 1 - rho$).
(b) $L_q = lambda^2 slash (mu(mu - lambda)) = 100 slash 75 = #ans[1.33]$.
(c) $W_q = L_q slash lambda = 0.133$ min $= 8$ s; $W = 8 + 4 = #ans[12 s]$.
(d) $P(N > 3) = 1 - (P_0 + P_1 + P_2 + P_3) = rho^4 = #ans[0.198]$.
(e) $P(W_q > t) = rho e^(-mu(1-rho) t) = (2 slash 3) e^(-15 (1 slash 3)(5 slash 60)) = #ans[0.439]$.
]

#question([Pooling two database servers: 2 × M/M/1 vs M/M/2], src: [Handout \#11])[
Two database servers each receive Poisson requests at 20/h (40/h in total) with exponential processing, mean 2 min. Proposal: merge the databases so either server can handle any request, but the mean processing time rises to 2.4 min. Compare the number of requests in the data center and the time an employee spends per request.
]
#solution[
*Status quo:* two independent M/M/1, $lambda = 20$/h, $mu = 30$/h. $L_q = 400 slash (30 dot 10) = 1.33$, $W_q = 1.33 slash 20 = 0.067$ h $= 4$ min, $W = 4 + 2 = #ans[6 min]$, $L = lambda W = 2$ per server, #ans[$L = 4$] in total.

*Proposal:* #model[M/M/2, $lambda = 40$, $mu = 25$, $rho = 0.8$, $lambda slash mu = 1.6$.]
$P_0 = [1 + 1.6 + 1.6^2/2 dot 1/0.2]^(-1) = 1 slash 9$, $L_q = (4 dot 0.8^3)/(2 dot 0.2^2) dot 1/9 = 2.844$.
$W_q = 2.844 slash 40 = 0.0711$ h $= 4.27$ min, $W = 4.27 + 2.4 = #ans[6.67 min]$, $L = 40 dot 6.67 slash 60 = #ans[4.44]$.
Pooling would help with equal speeds, but the 20% slower service outweighs it: #ans[keep the status quo].
]

#question([Single store server], src: [Handout \#12])[
Customers arrive at 15 per hour (Poisson); service takes about 3 minutes (exponential).
(a) Probability the salesperson is idle? (b) Average number waiting? (c) Average time in system? (d) Daily revenue if each customer spends \$10 (10 h/day)?
]
#solution[
#model[M/M/1, $lambda = 15$, $mu = 20$, $rho = 0.75$.]
(a) $P_0 = 1 - rho = #ans[0.25]$. (b) $L_q = 225 slash (20 dot 5) = #ans[2.25]$. (c) $W_q = lambda slash (mu(mu-lambda)) = 0.15$ h, $W = 0.15 + 0.05 = #ans[0.20 h = 12 min]$.
(d) The system is stable, so throughput $=$ arrival rate (not the service rate 20): $15 dot 10 dot \$10 = #ans[\$1,500]$ per day.
]

#question([Shoeshine shop: M/M/1/K with $rho > 1$], src: [Handout \#13])[
A shoeshine shop has 3 chairs; customers do not enter when there is no room. One agent serves 2 customers per minute; 3 customers per minute arrive. Both times exponential.
(a) Is the system stable? Average inflow rate? (b) Probability the system is full? (c) Average time in system for those who enter? (d) Probability the server is busy?
]
#solution[
#model[M/M/1/K with $K = 3$, $lambda = 3$, $mu = 2$, $rho = 1.5$.]
$P_0 = (1 - 1.5)/(1 - 1.5^4) = 0.1231$, $P_1 = 0.1846$, $P_2 = 0.2769$, $P_3 = 0.4154$.
(a) Yes, finite capacity makes it stable even with $rho > 1$. $lambda_e = lambda (1 - P_3) = 3 (0.5846) = #ans[1.754 /min]$.
(b) $P_3 = #ans[0.415]$.
(c) $L_q = rho^2 [(1 - 3 rho^2 + 2 rho^3)/((1-rho)(1-rho^4))] = 1.108$, $W_q = L_q slash lambda_e = 0.632$ min, $W = 0.632 + 0.5 = #ans[1.13 min]$.
(d) $1 - P_0 = #ans[0.877]$.
]

#question([Engine marriage and tires: queues in series], src: [Handout \#14])[
54 cars per hour arrive. Engine marriage has 3 stations, 3 minutes each; the next stage is a single tire station, 1 minute. All times exponential.
(a) Average queue length at each station? (b) Total average time waiting in line at the two stations?
]
#solution[
With Poisson arrivals and exponential service, the output of a stable M/M/c is again Poisson with rate $lambda$, so each stage can be analysed alone.
*Engine:* #model[M/M/3, $lambda = 54$, $mu = 20$, $rho = 0.9$, $lambda slash mu = 2.7$.] Table or formula: $P_0 = 0.0249$, $L_q = (27 dot 0.9^4)/(6 dot 0.01) dot 0.0249 = #ans[7.35]$, $W_q = 7.35 slash 54 = 0.136$ h $= 8.2$ min.
*Tires:* #model[M/M/1, $lambda = 54$, $mu = 60$, $rho = 0.9$.] $L_q = 54^2 slash (60 dot 6) = #ans[8.1]$, $W_q = 54 slash (60 dot 6) = 0.15$ h $= 9$ min.
(b) Total wait in line $approx 8.2 + 9 = #ans[17 min]$.
]

#question([Self-service store: hire an assistant?], src: [Handout \#15])[
Arrivals 30 per hour; one cashier serves 45 per hour. Each extra hour a customer spends in the system costs \$10 in lost profit. An assistant (\$4/h) would raise the service rate to 75 per hour. Poisson arrivals, exponential service.
(a) Is the assistant worthwhile? (b) How sensitive is the decision to the \$10 figure?
]
#solution[
#model[M/M/1; time in system $W = 1 slash (mu - lambda)$.]
(a) Now: $W = 1 slash 15$ h, lost profit $= lambda W dot 10 = 30 dot (1 slash 15) dot 10 = \$20$/h.
With assistant: $W = 1 slash 45$ h, lost profit $= 30 dot (1 slash 45) dot 10 = \$6.67$/h, plus \$4 wage $= \$10.67$/h.
#ans[Hire the assistant]: saves \$9.33/h.
(b) With cost $x$ per customer-hour, hire if $30 x slash 45 + 4 <= 30 x slash 15$, i.e. $(4 slash 3) x >= 4$, #ans[$x >= \$3$/h]. The decision holds as long as the true cost is above \$3.
]

#question([Airport radar: M/M/1 vs M/D/1], src: [Handout \#16])[
12 planes per hour arrive (Poisson) at a one-runway airport; landing takes 4 minutes on average (exponential). Waiting planes circle.
(a) Expected number of planes circling? (b) A new radar would make every landing take exactly 4 minutes. Expected number circling then? (c) The radar costs \$100/h; a plane in the air costs \$70/h. Adopt it?
]
#solution[
$lambda = 12$, $mu = 15$, $rho = 0.8$.
(a) #model[M/M/1]: $L_q = 144 slash (15 dot 3) = #ans[3.2 planes]$.
(b) #model[M/D/1 ($sigma = 0$)]: $L_q = rho^2 slash (2(1-rho)) = 0.64 slash 0.4 = #ans[1.6]$ (half of M/M/1).
(c) Cost of circling $= 70 lambda W_q = 70 L_q$. Old: $70(3.2) = \$224$/h. New: $100 + 70(1.6) = \$212$/h. #ans[Adopt the radar] (saves \$12/h).
]

#question([Earl's tune-up shop: how many mechanics?], src: [Handout \#17])[
Customers arrive at 5 per hour (Poisson). A tune-up takes 30 minutes (exponential). Earl cuts each bill by \$0.20 per minute the customer waits until the car is finished, and pays mechanics \$20/h. How many mechanics minimize total cost?
]
#solution[
#model[M/M/c, $lambda = 5$, $mu = 2$, $lambda slash mu = 2.5$], stable for $c >= 3$. "Until the car is finished" = time in system, so rebate cost $= 0.20 dot 60 dot lambda W = 12 L$ per hour; total $= 20c + 12 lambda W$.
#align(center, table(columns: 5, align: center,
  [$c$], [$L_q$], [$W$ (h)], [Rebates \$/h], [Total \$/h],
  [3], [3.511], [1.202], [72.13], [132.13],
  [4], [0.533], [0.607], [36.40], [*116.40*],
  [5], [0.130], [0.526], [31.56], [131.56],
  [6], [0.034], [0.507], [30.41], [150.41],
))
#ans[Hire 4 mechanics.]
]

#question([Toll booth and an electronic lane], src: [Handout \#18])[
One toll booth, 40 seconds per car (exponential), 70 cars per hour (Poisson).
(a) Average wait before paying? (b) Utilization of the collector? (c) A second, electronic lane scans stickers in exactly 5 seconds; 40% of cars buy stickers. Average wait for cars with and without stickers?
]
#solution[
$mu = 3600 slash 40 = 90$/h.
(a) #model[M/M/1]: $W_q = lambda slash (mu(mu - lambda)) = 70 slash (90 dot 20) = 0.039$ h $= #ans[2.33 min]$. (b) $rho = 70 slash 90 = #ans[77.8%]$.
(c) Stickers: #model[M/D/1], $lambda = 28$, $mu = 720$/h, $rho = 0.039$. $W_q = L_q slash lambda = lambda slash (2 mu (mu - lambda)) = 28 slash (2 dot 720 dot 692) = #ans[0.1 s]$.
No stickers: #model[M/M/1], $lambda = 42$, $mu = 90$: $W_q = 42 slash (90 dot 48) = 0.0097$ h $= #ans[35 s]$.
]

#question([Slot machine revenue], src: [Handout \#19])[
Slot machines run 12 h/day, 6 days/week. A player plays for 20 minutes on average (exponential) and loses \$30 before quitting. Players arrive at random at 12 per hour; one player per machine. Expected weekly revenue from five machines?
]
#solution[
Offered load $lambda slash mu = 12 dot (20 slash 60) = 4$ busy machines on average, fewer than 5, so (as in the handout) assume every arriving player gets to play. Revenue $= 12 "players/h" dot \$30 dot 12 "h" dot 6 "days" = #ans[\$25,920]$ per week.
#note[Strictly, with exactly 5 machines a player who finds all 5 busy leaves (an M/M/5/5 loss system). The blocking probability is $(4^5 slash 5!) slash sum_(k=0)^5 4^k slash k! = 0.20$, giving about \$20,760. This model is outside the course formula sheet.]
]
#partbar([PART B · DECISION ANALYSIS], dcol, "B")

#question([Oil drilling: decision criteria and EVPI], src: [Slides], col: dcol)[
An oil company must decide whether to drill an exploratory well. Drilling costs \$200,000. If oil is found it is worth \$800,000; if the well is dry it is worth nothing.
#align(center, table(columns: 3, align: center, [Decision], [Wet], [Dry], [Drill], [600k], [−200k], [Don't drill], [0], [0]))
(a) Which decision is best under maximax, maximin, minimax regret and equally likely?
(b) The probability that the site is wet is 0.4. Which decision maximizes expected value (Bayes' rule)? Draw the tree.
(c) What is the expected value of perfect information?
]
#solution[
(a) *Maximax* (optimist): best payoffs 600 vs 0 → #ans[Drill]. *Maximin* (pessimist): worst payoffs −200 vs 0 → #ans[Don't drill].
*Minimax regret*: regret $=$ (best in column) $-$ payoff.
#align(center, table(columns: 4, align: center, [Regret], [Wet], [Dry], [Max regret], [Drill], [0], [200], [*200*], [Don't drill], [600], [0], [600]))
→ #ans[Drill] (max regret 200). *Equally likely*: Drill $= (600 - 200) slash 2 = 200 > 0$ → #ans[Drill].

(b) $"EV(Drill)" = 0.4(600) + 0.6(-200) = 120$k, $"EV(Don't)" = 0$ → #ans[Drill, EV = \$120k].
#tree((t: "d", v: [120], ch: (
  (l: [Drill], n: (t: "c", v: [120], ch: ((l: [Wet 0.4], n: (v: [600])), (l: [Dry 0.6], n: (v: [−200]))))),
  (l: [Don't drill], cut: true, n: (v: [0])),
)))
(c) With perfect information you drill only if wet: $"EV"_"PI" = 0.4(600) + 0.6(0) = 240$k. $"EVPI" = 240 - 120 = #ans[\$120k]$, the most you would ever pay for any information.
]

#question([Newsvendor payoff table: all four criteria], src: [Slides], col: dcol)[
Payoffs $r_(i j)$ for ordering $i$ papers when $j$ are demanded:
#align(center, table(columns: 6, align: center,
  [Order \\ Demand], [6], [7], [8], [9], [10],
  [6], [30], [30], [30], [30], [30],
  [7], [10], [35], [35], [35], [35],
  [8], [−10], [15], [40], [40], [40],
  [9], [−30], [−5], [20], [45], [45],
  [10], [−50], [−25], [0], [25], [50],
))
Find the best order quantity under maximin, maximax, minimax regret, and expected value with $p(j) = 1 slash 5$.
]
#solution[
#align(center, table(columns: 5, align: center,
  [Order], [Min (maximin)], [Max (maximax)], [Max regret], [EV ($p = 1 slash 5$)],
  [6], [*30*], [30], [*20*], [*30*],
  [7], [10], [35], [*20*], [*30*],
  [8], [−10], [40], [40], [25],
  [9], [−30], [45], [60], [15],
  [10], [−50], [*50*], [80], [0],
))
Column maxima for regret are 30, 35, 40, 45, 50; e.g. regret(6, 10) $= 50 - 30 = 20$, regret(10, 6) $= 30 - (-50) = 80$.
Maximin → #ans[order 6] (guaranteed 30). Maximax → #ans[order 10] (could earn 50). Minimax regret → #ans[order 6 or 7] (max regret 20). Expected value → #ans[order 6 or 7] (EV 30), e.g. $E(7) = (10 + 35 dot 4) slash 5 = 30$.
]

#question([Oil drilling with a seismic test: Bayes and EVSI], src: [Slides · handwritten notes], col: dcol)[
Same oil problem, prior $P(W) = 0.4$, $P(D) = 0.6$. A seismic test reads Good (G) or Bad (B). The vendor certifies that wet sites test good three quarters of the time and dry sites test bad two thirds of the time.
(a) Find $P(G)$, $P(B)$ and the posterior probabilities.
(b) Draw the decision tree including the option to test. What is the optimal strategy and the expected value of sample information? What is the most you would pay for the test?
]
#solution[
(a) Likelihoods: $P(G|W) = 3 slash 4$, $P(B|W) = 1 slash 4$, $P(B|D) = 2 slash 3$, $P(G|D) = 1 slash 3$. Joint $P(A inter B) = P(A|B) P(B)$:
#align(center, table(columns: 4, align: center,
  [], [Wet (0.4)], [Dry (0.6)], [Marginal],
  [Good], [$0.75 dot 0.4 = 0.3$], [$1 slash 3 dot 0.6 = 0.2$], [$P(G) = 0.5$],
  [Bad], [$0.25 dot 0.4 = 0.1$], [$2 slash 3 dot 0.6 = 0.4$], [$P(B) = 0.5$],
))
Posteriors (Bayes): $P(W|G) = 0.3 slash 0.5 = #ans[0.6]$, $P(D|G) = 0.4$, $P(W|B) = 0.1 slash 0.5 = #ans[0.2]$, $P(D|B) = 0.8$.

(b) Given G: EV(Drill) $= 0.6(600) + 0.4(-200) = 280$ → drill. Given B: EV(Drill) $= 0.2(600) + 0.8(-200) = -40$ → don't drill.
#tree(colw: 3.0cm, rowh: 0.9cm, (t: "d", v: [140], ch: (
  (l: [Seismic test], n: (t: "c", v: [140], ch: (
    (l: [Good 0.5], n: (t: "d", v: [280], ch: (
      (l: [Drill], n: (t: "c", v: [280], ch: ((l: [W 0.6], n: (v: [600])), (l: [D 0.4], n: (v: [−200]))))),
      (l: [Don't], cut: true, n: (v: [0]))))),
    (l: [Bad 0.5], n: (t: "d", v: [0], ch: (
      (l: [Drill], cut: true, n: (t: "c", v: [−40], ch: ((l: [W 0.2], n: (v: [600])), (l: [D 0.8], n: (v: [−200]))))),
      (l: [Don't], n: (v: [0]))))),
  ))),
  (l: [No test], cut: true, n: (t: "d", v: [120], ch: (
    (l: [Drill], n: (t: "c", v: [120], ch: ((l: [W 0.4], n: (v: [600])), (l: [D 0.6], n: (v: [−200]))))),
    (l: [Don't], cut: true, n: (v: [0]))))),
)))
EV with test (before its cost) $= 0.5(280) + 0.5(0) = 140$k. $"EVSI" = 140 - 120 = #ans[\$20k]$. Strategy: test; drill only if Good. Pay at most \$20k for the test (compare: EVPI $= 120$k).
]

#question([Juan Lee's job offer: sequential decisions], src: [Slides], col: dcol)[
Juan has an offer of \$72,000 from A to Z Consulting and must answer by February 1. Mary's firm may offer him \$80,000 (he thinks with probability 0.6), but would not decide before February 15, and he would have to answer them by March 1. In mid-March there is a job fair where he is sure to get an offer: \$90,000 (prob. 0.1), \$70,000 (0.5) or \$60,000 (0.4). He maximizes expected salary. What should he do?
]
#solution[
Fold back from the right. Job fair: $"EV" = 0.1(90) + 0.5(70) + 0.4(60) = 68$k. If Mary's firm offers: accept 80 > 68. Waiting for Mary: $0.6(80) + 0.4(68) = 75.2$k $> 72$k.
#tree(colw: 3.3cm, rowh: 0.85cm, (t: "d", v: [75.2], ch: (
  (l: [Accept A–Z], cut: true, n: (v: [72])),
  (l: [Reject, wait], n: (t: "c", v: [75.2], ch: (
    (l: [Mary offers 0.6], n: (t: "d", v: [80], ch: (
      (l: [Accept], n: (v: [80])),
      (l: [Go to fair], cut: true, n: (t: "c", v: [68], ch: ((l: [0.1], n: (v: [90])), (l: [0.5], n: (v: [70])), (l: [0.4], n: (v: [60])))))))),
    (l: [No offer 0.4], n: (t: "c", v: [68], ch: ((l: [0.1], n: (v: [90])), (l: [0.5], n: (v: [70])), (l: [0.4], n: (v: [60]))))),
  ))),
)))
#ans[Reject A–Z; accept Mary's offer if it comes, otherwise go to the fair.] Expected salary \$75,200.
]

#question([Anticlotting drug: biochemical vs biogenetic], src: [Slides], col: dcol)[
#align(center, table(columns: 5, align: center,
  [R&D choice], [Investment], [Outcome], [Profit], [Prob.],
  table.cell(rowspan: 2)[Biochemical], table.cell(rowspan: 2)[\$10M], [Large success], [\$90M], [0.7],
  [Small success], [\$50M], [0.3],
  table.cell(rowspan: 2)[Biogenetic], table.cell(rowspan: 2)[\$20M], [Success], [\$200M], [0.2],
  [Failure], [\$0M], [0.8],
))
Which approach should the company take? What would make you doubt the answer?
]
#solution[
Net payoffs (profit minus investment): biochemical 80 / 40, biogenetic 180 / −20.
$"EV(Bio-chem)" = 0.7(80) + 0.3(40) = #ans[\$68M]$, $"EV(Bio-gen)" = 0.2(180) + 0.8(-20) = \$20M$.
#tree(colw: 3.4cm, rowh: 0.8cm, (t: "d", v: [68], ch: (
  (l: [Biochemical], n: (t: "c", v: [68], ch: ((l: [Large 0.7], n: (v: [80])), (l: [Small 0.3], n: (v: [40]))))),
  (l: [Biogenetic], cut: true, n: (t: "c", v: [20], ch: ((l: [Success 0.2], n: (v: [180])), (l: [Failure 0.8], n: (v: [−20]))))),
)))
#ans[Choose biochemical.] Biogenetic would need $P("success")$ with $p(180) + (1-p)(-20) >= 68$, i.e. $p >= 0.44$, to win, so the answer is robust unless the success probability is badly underestimated.
]

#question([DriveTek Research Institute], src: [Slides], col: dcol)[
A computer company will pay \$250,000 to the firm that wins and delivers a new tape drive. Preparing a proposal costs \$50,000, with a 50% chance of winning. If DriveTek wins, it can try: mechanical (\$120,000, success certain), electronic (\$50,000, success 0.5) or magnetic (\$80,000, success 0.7). It has time for only two approaches; if electronic or magnetic fails, it must then use mechanical. Should DriveTek submit a proposal, and how should it develop the drive?
]
#solution[
Leaves are net of all costs (in \$k). Mechanical: $250 - 50 - 120 = 80$. Electronic: success $250 - 50 - 50 = 150$; fail then mechanical $250 - 50 - 50 - 120 = 30$; EV $= 0.5(150) + 0.5(30) = 90$. Magnetic: success $250 - 50 - 80 = 120$; fail $250 - 50 - 80 - 120 = 0$; EV $= 0.7(120) + 0.3(0) = 84$.
#tree(colw: 3.1cm, rowh: 0.82cm, (t: "d", v: [20], ch: (
  (l: [Proposal], n: (t: "c", v: [20], ch: (
    (l: [Win 0.5], n: (t: "d", v: [90], ch: (
      (l: [Mechanical], cut: true, n: (v: [80])),
      (l: [Electronic], n: (t: "c", v: [90], ch: ((l: [OK 0.5], n: (v: [150])), (l: [Fail 0.5], n: (v: [30]))))),
      (l: [Magnetic], cut: true, n: (t: "c", v: [84], ch: ((l: [OK 0.7], n: (v: [120])), (l: [Fail 0.3], n: (v: [0]))))),
    ))),
    (l: [Lose 0.5], n: (v: [−50])),
  ))),
  (l: [No proposal], cut: true, n: (v: [0])),
)))
#ans[Submit the proposal] (EV \$20k > 0). If it wins, #ans[try electronic first], then mechanical if it fails.
]

#question([Two products and a market test: EVPI and EVSI], src: [Slides · Exercise \#4], col: dcol)[
Product A: gain \$100 with probability 0.6, lose \$40 with probability 0.4. Product B: gain \$50 or \$60 with probability 0.5 each. You can market only one.
(1) Which do you choose?
(2) A perfect test tells you if the market for A is good or bad; it is positive with probability 0.6. Value of this information?
(3) An imperfect test: the market is good with probability 5/6 when the test is positive and bad with probability 3/4 when it is negative; $P(+) = 0.6$. Value of this information?
]
#solution[
(1) $"EV"(A) = 0.6(100) + 0.4(-40) = 44$, $"EV"(B) = 0.5(50) + 0.5(60) = 55$ → #ans[B, EV = 55].

(2) Positive (0.6): A gives 100 > 55 → A. Negative (0.4): B gives 55. $"EV"_"PI" = 0.6(100) + 0.4(55) = 82$, $"EVPI" = 82 - 55 = #ans[27]$: pay at most \$27.

(3) Here the posteriors are given directly: $P("good"|+) = 5 slash 6$, $P("good"|-) = 1 slash 4$ (check: $0.6 dot 5 slash 6 + 0.4 dot 1 slash 4 = 0.6$ ✓).
Positive: $"EV"(A) = (5 slash 6)(100) + (1 slash 6)(-40) = 76.67 > 55$ → A. Negative: $"EV"(A) = (1 slash 4)(100) + (3 slash 4)(-40) = -5 < 55$ → B.
#tree(colw: 3.0cm, rowh: 0.82cm, (t: "c", v: [68], ch: (
  (l: [Positive 0.6], n: (t: "d", v: [76.67], ch: (
    (l: [A], n: (t: "c", v: [76.67], ch: ((l: [Good 5/6], n: (v: [100])), (l: [Bad 1/6], n: (v: [−40]))))),
    (l: [B], cut: true, n: (v: [55]))))),
  (l: [Negative 0.4], n: (t: "d", v: [55], ch: (
    (l: [A], cut: true, n: (t: "c", v: [−5], ch: ((l: [Good 1/4], n: (v: [100])), (l: [Bad 3/4], n: (v: [−40]))))),
    (l: [B], n: (v: [55]))))),
)))
$"EV"_"SI" = 0.6(76.67) + 0.4(55) = 68$, $"EVSI" = 68 - 55 = #ans[13]$ (less than EVPI = 27, as it must be).
]

#question([Make or buy with uniform demand], src: [Slides · Exercise \#3], col: dcol)[
Demand is 6, 7 or 8 with equal probability (single period). Selling price \$5, salvage \$1.50.
Option 1: produce in-house at \$3/unit, matching demand exactly.
Option 2: buy from a supplier at \$2.50/unit, ordering before demand is known.
Option 3: buy at \$2/unit before demand is known, but share 25% of revenues with the supplier.
What would you do?
]
#solution[
*Option 1:* margin $5 - 3 = 2$ on every unit sold, $E[D] = 7$ → EV $= #ans[\$14]$.

*Option 2:* profit $= 5 min(Q, D) + 1.5 (Q - D)^+ - 2.5 Q$.
#align(center, table(columns: 5, align: center,
  [$Q$], [$D = 6$], [$D = 7$], [$D = 8$], [EV],
  [6], [15], [15], [15], [15.00],
  [7], [14], [17.5], [17.5], [16.33],
  [8], [13], [16.5], [20], [*16.50*],
))
*Option 3* (sharing 25% of sales revenue, so \$3.75 kept per unit sold; salvage not shared): profit $= 3.75 min(Q, D) + 1.5 (Q - D)^+ - 2 Q$.
#align(center, table(columns: 5, align: center,
  [$Q$], [$D = 6$], [$D = 7$], [$D = 8$], [EV],
  [6], [10.5], [10.5], [10.5], [10.50],
  [7], [10], [12.25], [12.25], [11.50],
  [8], [9.5], [11.75], [14], [*11.75*],
))
#ans[Option 2, order 8 units: EV = \$16.50] (vs \$14 and \$11.75).
#note[Cheap overage: losing \$1 on a leftover unit vs \$2.50 margin lost on a shortage, so order high.]
]

#question([Two carriers with late-delivery penalties], src: [Slides · Exercise \#2], col: dcol)[
You must ship 10 air conditioners. Carrier \#1 guarantees delivery within a day for \$300 per shipment. Carrier \#2 charges \$240, but its transit time is exponential with mean 1 day. Penalties: none within a day, \$10 per AC between 1 and 2 days, \$15 per AC after 2 days. What would you do?
]
#solution[
Transit $T tilde "Exp"("mean" 1 "day")$, $P(T <= t) = 1 - e^(-t)$:
$P(T <= 1) = 1 - e^(-1) = 0.632$, $P(1 < T <= 2) = e^(-1) - e^(-2) = 0.233$, $P(T > 2) = e^(-2) = 0.135$.
#tree(colw: 3.4cm, rowh: 0.8cm, (t: "d", v: [283.55], ch: (
  (l: [Carrier 1], cut: true, n: (v: [300])),
  (l: [Carrier 2], n: (t: "c", v: [283.55], ch: (
    (l: [≤ 1 day 0.632], n: (v: [240])),
    (l: [1–2 days 0.233], n: (v: [340])),
    (l: [> 2 days 0.135], n: (v: [390])))))
)))
Expected cost of Carrier 2 $= 240 + 10 dot (10 dot 0.233 + 15 dot 0.135) = 240 + 43.55 = \$283.55$ (costs, so minimize).
#ans[Use Carrier \#2] (saves \$16.45 on average), unless you are risk averse: there is a 37% chance of paying more than \$300.
]

#question([StayFit dumbbells: value of waiting for a trade fair], src: [Slides · Exercise \#1], col: dcol)[
Unit cost \$60, price \$140, salvage \$20; one order only.
Option 1: order now; demand $tilde N(15000, 5000)$.
Option 2: wait a month for a trade fair. The fair's feedback is "high" ($N(22000, 1000)$), "medium" ($N(15000, 500)$) or "low" ($N(8000, 1000)$). When demand was actually High the feedback was high/medium/low in 80/15/5% of cases; when Medium, 10/85/5%; when Low, 5/25/70%. Demand is High (Low) if more than one standard deviation above (below) the mean, Medium otherwise. Waiting costs a fixed \$20,000 and raises unit cost to \$62.
What do you recommend?
]
#solution[
*Single-order (newsvendor) rule.* For $D tilde N(mu_D, sigma_D)$ order $Q^* = mu_D + z sigma_D$ with $Phi(z) = (p - c) slash (p - s)$; the optimal expected profit is $(p - c) mu_D - (p - s) sigma_D phi(z)$ ($phi$ = standard normal density).

*Option 1:* $Phi(z) = 80 slash 120 = 0.667$, $z = 0.431$, $Q^* = 15000 + 0.431(5000) = "17,154"$.
Expected profit $= 80(15000) - 120(5000) phi(0.431) = "1,200,000" - "600,000"(0.3637) = #ans[\$981,840]$.

*Option 2.* Priors from the definition of High/Low: $P(H) = P(L) = P(Z > 1) = 0.1587$, $P(M) = 0.6827$.
Probability of each signal $P(s) = sum P(s|"state") P("state")$:
$P("high") = 0.8(0.1587) + 0.1(0.6827) + 0.05(0.1587) = 0.2031$, $P("med") = 0.6437$, $P("low") = 0.1531$.
(Posteriors, if asked: $P(H|"high") = 0.625$, $P(M|"med") = 0.901$, $P(L|"low") = 0.725$.)
With $c = 62$: $Phi(z) = 78 slash 120 = 0.65$, $z = 0.385$, $phi(z) = 0.370$.
#align(center, table(columns: 4, align: center,
  [Signal], [$P(s)$], [$Q^* = mu + 0.385 sigma$], [Expected profit $78 mu - 120 sigma phi(z)$],
  [high], [0.2031], [22,385], [1,671,552],
  [medium], [0.6437], [15,193], [1,147,776],
  [low], [0.1531], [8,385], [579,552],
))
EV $= 0.2031("1,671,552") + 0.6437("1,147,776") + 0.1531("579,552") = "1,167,159"$; minus \$20,000 → #ans[\$1,147,159].
#ans[Wait for the fair] and order $Q^*$ for the signal received. The information is worth $"1,147,159" - "981,840" approx \$165k$ more than ordering now, after its costs.
]

#question([Telemore new product], src: [Quiz \#3 · Fall 2025], col: dcol)[
Success is twice as likely as failure. Success earns \$1,500,000; failure loses \$1,800,000. A market survey costs \$300,000. Successful products were predicted successful 80% of the time; unsuccessful products were predicted unsuccessful 70% of the time.
(a) Without the survey, what is the expected profit and the optimal decision?
(b) Find the EVPI with a decision tree. Should the survey be considered?
(c) With the survey: draw the tree, find the expected profit, the expected value of the survey's information, and the optimal actions.
]
#solution[
(a) $P(S) = 2 slash 3$. $"EV(Develop)" = (2 slash 3)(1.5) + (1 slash 3)(-1.8) = 1.0 - 0.6 = #ans[\$0.4M]$ > 0 → develop.

(b) Perfect information: develop only if success: $"EV"_"PI" = (2 slash 3)(1.5) + (1 slash 3)(0) = 1.0$M. $"EVPI" = 1.0 - 0.4 = #ans[\$0.6M]$ > \$0.3M, so the survey is worth considering (EVPI is only an upper bound).

(c) Likelihoods $P("PS"|S) = 0.8$, $P("PF"|U) = 0.7$.
$P("PS") = 0.8(2 slash 3) + 0.3(1 slash 3) = 0.633$, $P("PF") = 0.367$.
$P(S|"PS") = 0.533 slash 0.633 = 0.842$, $P(S|"PF") = 0.133 slash 0.367 = 0.364$.
Develop | PS: $0.842(1.5) + 0.158(-1.8) = 0.979$. Develop | PF: $0.364(1.5) + 0.636(-1.8) = -0.600$ → don't.
#tree(colw: 3.15cm, rowh: 0.82cm, (t: "d", v: [0.62], ch: (
  (l: [Survey], n: (t: "c", v: [0.62], ch: (
    (l: [Pred. S 0.633], n: (t: "d", v: [0.979], ch: (
      (l: [Develop], n: (t: "c", v: [0.979], ch: ((l: [S 0.842], n: (v: [1.5])), (l: [U 0.158], n: (v: [−1.8]))))),
      (l: [Don't], cut: true, n: (v: [0]))))),
    (l: [Pred. F 0.367], n: (t: "d", v: [0], ch: (
      (l: [Develop], cut: true, n: (t: "c", v: [−0.6], ch: ((l: [S 0.364], n: (v: [1.5])), (l: [U 0.636], n: (v: [−1.8]))))),
      (l: [Don't], n: (v: [0]))))),
  ))),
  (l: [No survey], n: (t: "d", v: [0.4], ch: (
    (l: [Develop], n: (t: "c", v: [0.4], ch: ((l: [S 2/3], n: (v: [1.5])), (l: [U 1/3], n: (v: [−1.8]))))),
    (l: [Don't], cut: true, n: (v: [0]))))),
)))
EV with survey (before its cost) $= 0.633(0.979) = 0.62$M. $"EVSI" = 0.62 - 0.40 = #ans[\$0.22M]$ < \$0.30M cost (net EV $0.62 - 0.30 = 0.32 < 0.40$).
#ans[Do not survey; develop the product] (EV \$0.4M).
]

#question([Loebuck Grocery milk order], src: [Quiz \#3 · Fall 2023], col: dcol)[
Weekly demand is 15 cases (prob. 0.45) or 20 cases (0.55). A case costs \$10 and sells for \$12; unsold cases go to a farmer for \$2; each case short costs \$4 of ill will on top of the lost margin.
(a) Payoff table. (b) Expected value of each order quantity; best decision. (c) Regret table; minimax regret decision. (d) EVPI with a tree. (e) An assistant predicts "high" correctly 70% of the time when demand is high, and predicts "high" 20% of the time when demand is low. Compute the EVSI with a tree.
]
#solution[
(a)–(c) Payoff $= 12 min(Q, D) - 10 Q + 2 (Q - D)^+ - 4 (D - Q)^+$. E.g. $Q = 17, D = 15$: $180 - 170 + 4 = 14$; $Q = 17, D = 20$: $204 - 170 - 12 = 22$.
#align(center, table(columns: 6, align: center,
  [$Q$], [$D = 15$ (0.45)], [$D = 20$ (0.55)], [EV], [Regret 15 / 20], [Max regret],
  [15], [30], [10], [*19.0*], [0 / 30], [30],
  [16], [22], [16], [18.7], [8 / 24], [24],
  [17], [14], [22], [18.4], [16 / 18], [*18*],
  [18], [6], [28], [18.1], [24 / 12], [24],
  [19], [−2], [34], [17.8], [32 / 6], [32],
  [20], [−10], [40], [17.5], [40 / 0], [40],
))
Expected value → #ans[$Q^* = 15$, EV = \$19]. Minimax regret → #ans[$Q = 17$] (max regret 18).

(d) Knowing demand you order 15 (payoff 30) or 20 (payoff 40): $"EV"_"PI" = 0.45(30) + 0.55(40) = 35.5$, $"EVPI" = 35.5 - 19 = #ans[\$16.5]$.

(e) $P("PH"|H) = 0.7$, $P("PH"|L) = 0.2$. Joint: $P("PH" inter H) = 0.385$, $P("PH" inter L) = 0.09$ → $P("PH") = 0.475$; $P("PL" inter H) = 0.165$, $P("PL" inter L) = 0.36$ → $P("PL") = 0.525$.
Posteriors: $P(H|"PH") = 0.81$, $P(L|"PL") = 0.69$.
Best order after each prediction (checked over all $Q$): PL → $Q = 15$: $0.69(30) + 0.31(10) = 23.71$; PH → $Q = 20$: $0.19(-10) + 0.81(40) = 30.53$.
#tree(colw: 3.25cm, rowh: 0.8cm, (t: "d", v: [26.95], ch: (
  (l: [Hire assistant], n: (t: "c", v: [26.95], ch: (
    (l: [Pred. low 0.525], n: (t: "d", v: [23.71], ch: (
      (l: [Q = 15], n: (t: "c", v: [23.71], ch: ((l: [L 0.69], n: (v: [30])), (l: [H 0.31], n: (v: [10]))))),
      (l: [Q = 20], cut: true, n: (t: "c", v: [5.71], ch: ((l: [L 0.69], n: (v: [−10])), (l: [H 0.31], n: (v: [40])))))))),
    (l: [Pred. high 0.475], n: (t: "d", v: [30.53], ch: (
      (l: [Q = 15], cut: true, n: (t: "c", v: [13.79], ch: ((l: [L 0.19], n: (v: [30])), (l: [H 0.81], n: (v: [10]))))),
      (l: [Q = 20], n: (t: "c", v: [30.53], ch: ((l: [L 0.19], n: (v: [−10])), (l: [H 0.81], n: (v: [40])))))))),
  ))),
  (l: [Don't hire], cut: true, n: (v: [19])),
)))
$"EV"_"SI" = 0.525(23.71) + 0.475(30.53) = 26.95$, $"EVSI" = 26.95 - 19 = #ans[\$7.95]$ per week (the official solution rounds to \$7.98). Hire the assistant only if they cost less than that.
]
#partbar([PART C · MIXED CASE (QUEUING + DECISION ANALYSIS)], mcol, "C")

#question([Hydra Pump Inc.], src: [Case + solution slides], col: mcol)[
Demand for pump XYZ is 10 per month; price \$50,000, production cost \$15,000. Part kits arrive at final assembly as a Poisson process with mean 10 per month; final assembly time is exponential with mean 2 days (30-day month). A pump leaking more than 4.5 ml/h is returned; it is repaired (10% of cost, \$1,500) and returned with a \$1,000 rebate.
Parts that wait 7 days or more in the assembly queue get bad seals, so all those units are fully inspected after assembly at \$2,000 each, which fixes them. Units that waited less are shipped uninspected; their leakage is normal with mean 3.75 ml/h and standard deviation 1 ml/h. Cash flows continue in perpetuity; the cost of capital is 12% per year compounded monthly.
*Proposal 1:* a \$250,000 quality training program cuts the standard deviation of leakage of uninspected units to 0.3 ml/h.
*Proposal 2:* a \$500,000 technology cuts the mean assembly time to 1 day (still exponential).
Evaluate both proposals against the status quo and make a recommendation.
]
#solution[
Revenue is the same in every option, so compare the present value of costs. Monthly rate $1%$; a perpetuity of $A$ per month is worth $A slash 0.01$.
Cost of a returned unit $= "1,500" + "1,000" = \$"2,500"$. Per-unit tree (costs):
#tree(colw: 3.4cm, rowh: 0.8cm, (t: "c", v: [cost], ch: (
  (l: [Inspect $P(W_q >= 7 "d")$], n: (v: [2,000])),
  (l: [Not inspected], n: (t: "c", v: [], ch: (
    (l: [Rejected], n: (v: [2,500])),
    (l: [Not rejected], n: (v: [0])))))
)))

*Status quo.* #model[M/M/1 at final assembly, $lambda = 10$/month, $mu = 30 slash 2 = 15$/month, $rho = 2 slash 3$.]
$ P("inspect") = P(W_q >= t) = rho e^(-mu (1 - rho) t) = (2/3) e^(-15 (1 slash 3)(7 slash 30)) = 0.207 $
$P("reject" | "uninspected") = P(X > 4.5) = 1 - Phi((4.5 - 3.75) slash 1) = 1 - Phi(0.75) = 1 - 0.7734 = 0.2266$.
Cost per unit $= 0.207(2000) + 0.793(0.2266 dot 2500) = 414 + 0.793(566.5) = \$863.2$.
Monthly $= 10 dot 863.2 = "8,632"$; $"PV" = "8,632" slash 0.01 = #ans[\$863,230]$.

*Proposal 1.* Same queue ($P("inspect") = 0.207$); $z = 0.75 slash 0.3 = 2.5$, $P("reject") = 1 - 0.9938 = 0.0062$.
Cost per unit $= 414 + 0.793(0.0062 dot 2500) = 414 + 12.3 = \$426.3$; $"PV" = "250,000" + "4,263" slash 0.01 = #ans[\$676,290]$.

*Proposal 2.* #model[M/M/1 with $mu = 30$/month, $rho = 1 slash 3$.] $P("inspect") = (1 slash 3) e^(-30 (2 slash 3)(7 slash 30)) = (1 slash 3) e^(-4.667) = 0.00314$; $P("reject") = 0.2266$ as before.
Cost per unit $= 0.00314(2000) + 0.99686(566.5) = \$571.0$; $"PV" = "500,000" + "5,710" slash 0.01 = #ans[\$1,070,960]$.

#align(center, table(columns: 4, align: center,
  [], [Status quo], [Proposal 1], [Proposal 2],
  [PV of costs], [\$863,230], [*\$676,290*], [\$1,070,960],
))
#ans[Recommend Proposal 1] (saves about \$187k in PV over the status quo). Proposal 2 nearly eliminates inspections but the leakage spread, which drives most of the cost, is unchanged.
#note[Using unrounded $P("inspect") = 0.2076$ gives \$864,152 / \$677,506 / \$1,071,062; same ranking.]
]
