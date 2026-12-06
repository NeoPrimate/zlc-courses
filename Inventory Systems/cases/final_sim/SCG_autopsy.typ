#set document(title: "SCG 3-day game: autopsy", author: "leanmachine")
#set page(paper: "a4", margin: (x: 1.8cm, y: 2cm), numbering: "1")
#set text(size: 10pt, lang: "en")
#set par(justify: false, leading: 0.6em)
#set heading(numbering: none)
#show heading.where(level: 1): set text(size: 17pt)
#show heading.where(level: 2): it => { v(0.6em); text(size: 13pt, it) }
#show heading.where(level: 3): set text(size: 11pt)
#show raw.where(block: true): it => block(fill: luma(244), inset: 7pt, radius: 3pt, width: 100%, text(size: 8pt, it))
#show table: set text(size: 8pt)
#set table(stroke: 0.4pt + luma(170), inset: 4pt, fill: (x, y) => if y == 0 { luma(225) })
#show table.cell.where(y: 0): set text(weight: "bold")

= Supply Chain Game (3-day) — autopsy of how leanmachine played it

Written 6 Dec 2026 by Claude, for Kevin and for anyone who wants to repeat the approach.

Sources:

- `SCG_decision_log.md`;
- the exports and screenshots in `New data\`;
- the planners `..\scg_planner_3day.v3.html` and `.v4.html`;
- the monitor scripts `standings_monitor.js` (Chrome) and `edge_day_refresh.js` (Edge);
- the simulation scripts, now in `tools\` (see `tools\README.md`);
- our conversation, including the standings logs Kevin pasted.

Where a number comes only from the conversation and was not re-checked against an export, it says so.

#line(length: 100%, stroke: 0.5pt + luma(160))

== 1. Result and scorecard

*Final: 1st of 8, about \$26.44M* (Kevin's figure at the end). The last standings line we logged, at 16:45 on 4 Dec (about day 1457), was:

#table(columns: (auto, 1fr, 1fr, 1fr),
  table.header([Rank], [Team], [Cash at \~day 1457], [Behind us]),
  [1], [*leanmachine*], [*\$26.432M*], [—],
  [2], [carmenrebecajanire], [\$26.021M], [\$0.41M],
  [3], [motojay], [\$25.884M], [\$0.55M],
  [4], [eoq], [\$25.878M], [\$0.55M],
  [5], [ninjas2026], [\$25.672M], [\$0.76M],
  [6], [masterplan], [\$25.062M], [\$1.37M],
  [7], [motherstockers], [\$22.734M], [\$3.70M],
  [8], [donothing], [\$12.190M], [\$14.24M],
)

Positions 2–8 may have moved slightly over the last 3 game days. Demand was nearly zero by then, so no ranking change is likely.

=== Projections compared with the result

#table(columns: (auto, 1fr, 1fr, 1fr, 1fr),
  table.header([When], [Projected end cash], [Projected rank], [What it got right], [What it got wrong, and why]),
  [Day \~1146–1165], ["\~\$26M"], ["1st, \$3–4M ahead of eoq"], [End cash close], [The rank margin was badly wrong. I assumed eoq held little stock. Its cash rate later showed it was selling down ≥4,000 drums],
  [Day 1174], [\~\$26.65M (independent simulation, 400 runs)], [—], [Within \~1% of the result], [Lost sales: I first called them "a few", then re-projected 2,500–6,000. The true figure was nearer 8,000. End cash barely moved because we were limited by supply, not demand],
  [Day 1239], [\~\$26.65M], ["too close to call" with eoq], [Calopeia warehouse empty \~day 1300 (actual: it ran low from about then)], [—],
  [Day \~1330], [—], ["Likely 2nd, \$0.3–0.6M behind ninjas2026"], [ninjas2026 had the better capacity mix mid-game], [Wrong. ninjas2026 lost the lead in the endgame by paying for batches late (see §7)],
  [Day 1373], [\~\$26.57M for the v4 schedule], [1st/2nd with ninjas], [About right], [—],
  [Day 1421], [\$26.46M for the v4 schedule; *\$26.80M* for the plan we used (recent-demand case)], [—], [The _differences_ between options], [The absolute level was about \$0.36M too high. Main cause: a starting-cash error in the model (below)],
  [Day 1440], [\~\$26.4M (hand estimate: remaining drums × price + interest)], [1st, likely], [*Almost exact*], [—],
)

*Why the day-1421 model was \$0.36M high.* The model started from the cash export of day 1420 (\$23.057M). Two batch payments happened just after that reading: Fardo 200 at day 1420.18 (−\$201.5k) and Calopeia 400 at 1420.23 (−\$401.5k). The standings log shows them at 13:11 and 13:12 that day. The model treated those batches as already paid, so it started about \$0.6M too high.

Other effects partly offset that error. The game lets an order wait 1 day before it is lost, while the model loses it at once, so the game sold more. Sorange demand also ran higher than the case used.

This error was the same for every option tested on that day, so the comparisons and recommendations stand. *Lesson:* when re-basing a model, check whether any batch started between the cash reading and the start time.

#line(length: 100%, stroke: 0.5pt + luma(160))

== 2. Timeline of decisions

Game facts used throughout:

- A batch costs \$1,500 + \$1,000 per drum, and capacity costs \$50k per drum/day.
- A truck costs \$15k per 200 drums and takes 7 days.
- Fulfilment costs \$150 in the same region, \$200 on the same continent, and \$400 between Fardo and the mainland.
- The price is \$1,450, and cash earns 10% a year.
- Demand falls to 0 between days 1430 and 1460.

#table(columns: (auto, 1fr, 1fr, 1fr, 1fr, 1fr),
  table.header([Day], [Decision], [Evidence at the time], [Alternatives tested], [Expected value (range)], [What actually happened]),
  [730], [Build Sorange warehouse + factory 61/day (\$3.55M); Fardo warehouse + factory 15/day (\$1.25M)], [Sorange grows linearly and becomes the biggest market. Fardo is across the water, which costs \$400/drum to serve from the mainland], [Planner v1–v3 scenarios. Mixes such as 70/84 were not compared explicitly at the time], [Planner showed both builds paying back], [Both paid back. ninjas2026's 70/84 mix earned about \$3k/day more in mid-game, but that did not decide the final result],
  [730], [Calopeia factory 70 → 84.05 (+14.03, live day 861). Route: truck, order point 7000, quantity 400], [Build stock in the low season instead of buying peak capacity], [Capacity vs stock trade-off in the planner], [—], [Factory ran flat out all game],
  [730–732], [*Mistake:* order point and quantity entered swapped (OP 400 / Q 7000)], [—], [—], [—], [Caught before any wrong batch started. Cost \$0],
  [\~734], [Fulfilment "nearest". Calopeia warehouse serves Calopeia, Sorange, Tyran, Entworpe], [Cheapest fulfilment], [—], [—], [Kept to the end],
  [\~796], [Planner restarted as v3 from the real position], [Real data replaced planning assumptions], [—], [—], [v3 used for the rest of the game],
  [\~820], [Sorange route OP 1500 / Q 400; Fardo 650 / 200], [1500 covers the 7-day truck lead time while keeping stock low], [—], [—], [About 1,000 drums lost on days 827–840 while the new factories ramped up (expected)],
  [922], [Thorough cross-check. *No change*], [—], [Re-tune (+\$64k ±9k); Sorange +5 capacity (+\$97k to −\$119k); Fardo +2 capacity (+\$30–62k)], [Nothing cleared the \$80k threshold robustly], [In hindsight the small, safe gains (Fardo +2) were worth taking (lesson 7)],
  [\~995], [*Sorange warehouse serves Sorange only* (outside proposal, checked)], [Saves about \$50/drum of fulfilment], [Kept as it was], [+\$200–280k, mostly after day 1050], [Kept. About \$11k lost by doing it late],
  [1110], [*Calopeia order point 7000 → 12000*], [Peak demand (\~215/day) would exceed capacity (160/day) by \~8,800 drums], [Capacity purchase], [—], [Warehouse peaked at 7,044 on day 1161, below the 8,500–9,000 hoped for. The factory already ran non-stop, so the higher order point never actually limited it],
  [1146–1165], [No capacity purchase], [Capacity bought then arrives \~day 1255 and pays back \~\$47k per \$50k], [—], [Negative], [Correct],
  [1174], [Full cross-check. *Sorange: quantity 200 from 1430 (was 1412), 0 from 1437 (was 1445)*], [Independent simulation back-tested to within \~50 drums over days 1166–1174. 400 test runs, 7 demand stress cases], [Stop days and final batch sizes per factory, mail, capacity +2 to +20 at each site, 4 serve-region variants], [+\$114k ±4k (range +\$22k to +\$418k). Capacity −\$96k to −\$1.07M; mail −\$63k; tick variants −\$20k to −\$8.6M], [Adopted, then superseded at 1421],
  [1239], [Check. No change], [Calopeia warehouse 3,551, falling faster than projected], [Unticking Tyran/Entworpe (+\$30–46k at most, \$0 in low demand); Calopeia stop 1429 → 1430 (+\$32k)], [—], [Calopeia 1430 idea kept as "optional"],
  [1373], [*Endgame re-plan (v4)*: Fardo Q 0 on 1420; Calopeia Q 200 on 1422, 0 on 1429; Sorange Q 200 on 1430, 0 on 1437. Calopeia-1430 *withdrawn*], [Exports to day 1373], [Calopeia 1430, mail, Fardo variants, capacity], [\~\$26.57M. Calopeia-1430: +\$34k at forecast, −\$146k to −\$220k if demand fell 15–30%], [v4 planner saved with these rows in its Schedule table],
  [\~1380], [*Outside proposal rejected* (Calopeia 200 now / 0 at 1430; Sorange 200 at 1395 / 0 at 1440; Fardo mail 50; order points 1000/900/350)], [—], [500 runs per case], [+\$67k at forecast or higher; −\$132k at ×0.85; −\$501k at ×0.7], [Rejected],
  [\~1417–1420], [*Mistake: Fardo quantity 0 entered after 1420.18*, so one more 200 batch started (−\$201.5k)], [Advice was "set it now" around day 1417, with no batch start time given], [—], [—], [The extra 200 drums arrived at 1440.5 and, thanks to the mainland tick below, sold to the mainland. In the end it was roughly break-even, by luck rather than judgement],
  [1421], [*Fardo warehouse serves all mainland regions too*], [Fardo had \~583 drums coming against \~215 of Fardo demand. The surplus would otherwise be worth \$0], [Normal routing; worst-case "Fardo first" routing (`endsim4b.js`)], [+\$122k to +\$372k on average across demand cases. Worst run −\$8k. Still positive if Fardo came first for Tyran and Entworpe], [Worked: 34 Sorange + 4 Tyran drums on day 1426, 226 mainland drums on 1427–1429. Fardo then lost about 145 of its own sales on 1429–1440. Net clearly positive: without it, about 370 Fardo drums would have been left over],
  [1421 → \~1425], [*Calopeia: Q 200, then Q 0 between 1425.0 and 1427.3* (skip the 1427.37 batch)], [Recent demand below the model: Sorange \~114/day vs 129, Fardo \~9 vs 16.5], [Current v4; "stop now"; combinations], [Combined with the Sorange stop: +\$120k at recent demand, +\$329k at ×0.9, −\$73k at ×1.1, −\$85k at the old forecast], [Done at \~1425],
  [1421 → \~1430], [*Sorange: Q 0 between 1430 and 1436.3* (skip the 1436.36 batch; keep the 400 at 1429.81)], [Same], [1432, 1434, 1437 (all identical within the window)], [See above], [Done at \~1430. The 1429.81 batch (400) was confirmed running],
  [\~1428], [Mail for the last batches: *no*], [—], [Calopeia last batch, Sorange last batch, both], [−\$1k to −\$42k], [Not used],
  [1440], [Final check: all routes Q 0, no batches in production, 600 drums left (Fardo 200 on hand, Sorange 400 arriving 1443.4)], [Exports at 15:11], [New batch now: about +\$28k at best, about −\$90k if demand were 20% lower], [—], [No change. All 600 drums sold by about day 1450],
)

#line(length: 100%, stroke: 0.5pt + luma(160))

== 3. Method: how the data was analysed

=== 3.1 Getting the data out of the game

- Kevin downloaded the exports from the game menus: demand and lost demand by region, cash, finished-goods inventory per warehouse, WIP per factory, shipments per warehouse. They went into `New data\` (or Downloads) as `.xlsx` files.
- *Parsing.* In late November the analysis used Python (`openpyxl`, `scipy`; scripts kept in `tools\early_python\`). By 4 Dec, Python was no longer available in the shell, so all parsing moved to Node.js. `tools\rd2.js` is a \~10-line reader that unzips the `.xlsx` with Node's built-in `zlib` and pulls out the first sheet's rows, with no packages needed. Each export became a JSON file in a dated folder (`dl2`, `nd7`, `nd8`, `nd9`).
- Kevin also sent screenshots of every setting screen, both before and after pressing ok. The final settings are confirmed in `New data\Screenshot 2026-12-04 151420/151438/151456.png`.

=== 3.2 The planner (HTML)

- `scg_planner_3day.v3.html` is a single-page planner. It holds the demand model, capacity and stock plan, and a *Schedule* table listing what to set in the game on which day.
- *v4* (`scg_planner_3day.v4.html`) was made on day 1373 by a small patch script (`tools\patch_v4.js`). The script removes the planner's own route rows from day 1400 onwards and inserts the re-checked endgame rows.
- A first v4 put the endgame plan on a separate "Endgame" page. Kevin rejected that ("make it like the other one so that I can clearly see"), so the rows went back into the Schedule table. On day 1421 the rows were edited again: Fardo serve-region, Calopeia 0 at 1425, Sorange 0 at 1430.

=== 3.3 The independent simulation

The planner was built by the same analyst who would be checking it, so after Kevin asked for a full cross-check (day 1174) a separate simulation was written: `endsim.js`, later re-based as `endsim2`, `endsim3` and `endsim4`. Details are in `tools\README.md`. In short:

- *Start* from the real position: cash, warehouse stock, trucks on the road with arrival times, the batch in production.
- *Demand per region:*
  - Calopeia uses one of the past years' seasonal shapes, scaled ±8%.
  - Sorange uses a linear trend with slope uncertainty, or a flat level.
  - Tyran and Fardo use recent averages, ±20% and ±15%.
  - Entworpe arrives only as *250-drum orders* at a random rate.
  - Everything falls linearly to 0 from day 1430 to 1460.
  - Daily demand is Poisson and arrives as small orders in random order.
- *Order filling:* the first allowed warehouse that can fill the whole order ("nearest").
- *Production:* deterministic batch timing (batch size ÷ capacity).
- *Costs:* as listed in §2.
- *Back-test:* on day 1174, the model replayed days 1166–1174 to within about 50 drums of the actual warehouse stock.
- *Comparison discipline:*
  - Every policy runs on the *same* random scenarios (common random numbers), so a difference is the policy, not the noise.
  - Settings were searched on *150 training scenarios* and judged on *400 separate test scenarios* (`search.js`).
  - Every recommendation was also run under *demand stress cases*: ×0.7, ×0.85, ×0.9, ×1.1, flat Sorange, low Fardo, no observed data.
- *The decision rule that emerged:* at the end of the game, an unsold drum loses about \$1,080, while a missed sale loses only about \$190–220 of margin. So stop early unless the later batch is very likely to sell.

=== 3.4 Batch timing (deterministic)

A factory starts the next batch the moment the previous one finishes, as long as stock plus en route is at or below the order point (always true for us late in the game):

#table(columns: (auto, 1fr, 1fr, 1fr, 1fr),
  table.header([Factory], [Capacity], [Q 400 takes], [Q 200 takes], [Batch starts we used]),
  [Calopeia], [84.05/day], [4.76 days], [2.38 days], [1420.23 (400) → 1424.99 (200) → _1427.37 skipped_],
  [Sorange], [61.02/day], [6.56 days], [3.28 days], [1416.70 → 1423.26 → 1429.81 (400) → _1436.36 skipped_],
  [Fardo], [15/day], [—], [13.33 days], [1406.84 → 1420.18 (200, the late-stop mistake) → _1433.51 skipped_],
)

*Quantity 0 only takes effect at the next batch start.* That is why any day inside a window (for example Sorange 1430 to 1436.3) gives the same result.

=== 3.5 Reading the rivals from the standings

The standings show only cash. These patterns were used, each checked against our own known events:

#table(columns: (auto, 1fr, 1fr),
  table.header([Pattern], [Meaning], [How we confirmed it]),
  [Sudden drop of \~\$0.2M / \~\$0.4M / \~\$0.6M], [A batch of \~200 / \~400 / \~600 drums was paid for], [Our own drops matched our batch starts, for example −\$432k at 14:09 for the Sorange 400 at 1429.81],
  [Sudden jump of +\$0.15–0.5M], [A truck arrived and waiting orders were filled (orders wait up to 1 day)], [Our +\$495k at 13:53 matched the Calopeia truck at 1427.23],
  [Several teams rising by the *same amount at the same moment*], [All teams face the same customer orders; those teams all had stock], [+\$99k each for ninjas, carmen and eoq at 15:27:40],
  [A team flat while others rise], [Out of stock], [Our own flat spells: 14:01–14:08, 14:45–15:00, 15:22–15:28],
  [+\$7k steps only], [Interest on \~\$26M (about \$7k per game day)], [Us and carmen moved identically after 16:08],
  [Cash rising faster than \~\$40k/day in mid-game], [Selling down stock held, not just production], [eoq's \$97k/day on days 1165–1239],
)

*Monitors:*

- *Chrome* (`standings_monitor.js`): refreshes the standings every 60 s and records each team's cash in browser storage. `scgShow()` shows the log, `scgCSV()` downloads it, `scgStop()` stops it.
- *Edge* (`edge_day_refresh.js`): re-reads the main page every 50 s (the interval was 6 min, then 1 min, then 50 s) and logs the day and cash.

Both are pasted into the browser Console (F12). They make one light request a minute.

=== 3.6 Game time

*1 game day ≈ 5.93 real minutes* (day 1380 = 09:11 and day 1460 = 17:05 on 4 Dec). Settings were timed with this. For example, the Calopeia truck due at day 1427.23 was expected at about 13:51 and showed in the standings at 13:53.

I first said "60 s ≈ 10 game days", which was wrong by a factor of about 60.

#line(length: 100%, stroke: 0.5pt + luma(160))

== 4. Rules we learned the hard way

#table(columns: (auto, 1fr, 1fr),
  table.header([Rule], [How we learned it], [Cost or consequence]),
  [Trucks take *7 days*. The "truck" column of the finished-goods export counts only drums on the road; the batch still in the factory is in the WIP export], [Misreading these early led to a wrong "fix" to correct settings], [Re-work, no direct loss],
  [*Quantity 0 stops a route, order point 0 does not.* The running batch still finishes, and the change only bites at the next batch start], [Kevin asked "What does quantity 0 do?". The Fardo stop came 0.2 days late], [One unwanted 200 batch (−\$201.5k, later sold)],
  [Order point and quantity can be swapped by mistake], [Day 730], [Caught in time],
  ["Nearest" only uses warehouses that *can fill* the order; "serve region?" ticks decide who may serve whom], [Confirmed by Fardo shipping to the mainland only when the mainland warehouses were empty], [Enabled the Fardo mainland tick],
  [*Orders wait 1 day, then are lost* ("Each order must be filled within 1 day or the order is lost", Corporate settings page)], [Seen in the data first: no lost sales during a 0.8-day stock-out, then a 201-drum drop in half a day when the truck came. Confirmed by Kevin's screenshot of the settings page], [Explained the cash jumps; the model was slightly pessimistic],
  [Revenue is booked *when the warehouse ships to the customer*, not when the factory makes the drums or the truck arrives], [Kevin's question about factory, warehouse and shipping], [—],
  [*Leftover stock is worth \$0*; the score is cash only], [—], [Drove the early stops],
  [All teams see the *same demand stream*], [Identical cash increments across teams], [Let us read rivals' stock status],
)

#line(length: 100%, stroke: 0.5pt + luma(160))

== 5. How Kevin worked with Claude and validated the output

- *Every setting was screenshotted* and sent with "ok?" before and after pressing ok: route menus, warehouse menus, the Corporate settings page. Claude checked each against the plan, and twice asked for "plot wip" to confirm the batch that should still run.
- *Fresh exports* at each decision point (days 1165, 1174, 1239, 1373, 1421, 1428, 1440), not projections alone.
- *Standings logs* pasted repeatedly, with questions like "anything here that may help?", "who is still selling?", "can they still catch us?". Claims about rivals were tested against what rival teams said ("ninjas say they have 150 in Fardo and 500 in Calopeia").
- *Question types* that forced better answers:
  - "Is this helping or hurting?" (the Fardo shipments export);
  - "Which direction is better?" and "1430 to 1436.3 is a huge range" (forced a precise answer);
  - "Are you sure? Be thorough and ensure it is the best plan" (forced the worst-case test);
  - "Selling or interest?" (forced the interest arithmetic);
  - "What could explain this −\$419k?" (forced listing alternatives).
- *Standing demands:*
  - be brief ("No essays", "Lots of noise. Few words", "brief!");
  - give exact settings;
  - show plans in the planner's Schedule table, not on a separate page;
  - keep a decision log, including what we would change if we played again;
  - never claim "optimal".

#line(length: 100%, stroke: 0.5pt + luma(160))

== 6. Where Kevin challenged, and what changed

#table(columns: (auto, 1fr, 1fr, 1fr, 1fr),
  table.header([\#], [What Claude said first], [Kevin's challenge], [What Claude did differently], [Did it improve the result?]),
  [1], [Day \~1174: "a few lost sales late in the peak"], ["Where do we expect to lose a few sales?" and "But we are getting lots of lost demand already"], [Re-projected: warehouse empty \~1325–1357, then 2,500–6,000 lost; later \~8,000. Logged as a correction], [Honesty, yes. Cash, no: capacity still did not pay back, so no setting changed],
  [2], [eoq "holds low stock", so we would end \$3–4M ahead], ["EOQ bought large capacity… now lots of cash and probably low stock. How does this compare?" and "Not sure why they would hold more stock with their higher capacity"], [Computed the maximum cash growth from production alone (\~\$40k/day). eoq's \$97k/day meant it was selling ≥4,000 drums of stock. Called the race "too close to call"], [Yes, in judgement. It became the main tool for reading rivals],
  [3], ["60 s ≈ 10 game days" (monitor timing)], ["It refreshes after how long?" and later screenshots with the day], [Re-derived 1 game day ≈ 5.93 min from the clock and day counter], [Yes: correct monitor intervals and exact timing of settings],
  [4], [Day 1239: optional Calopeia stop 1429 → 1430 (+\$32k)], ["Cross check all scenarios… instead of jumping to conclusions"], [Stress-tested on day 1373: +\$34k at forecast, −\$146k to −\$220k if demand fell 15–30%. Withdrawn], [Yes. Demand did fall below forecast for weeks],
  [5], [Day 1174: plan from the planner only], ["In the past you made claims which turned out wrong. Cross check all scenarios"], [Built the independent simulation: back-test, 150/400 train/test split, 7 stress cases, every lever], [Yes: Sorange stop change +\$114k, and many tempting changes ruled out],
  [6], [v4: a separate "Endgame plan" page], ["Come on now. This is so messy. Make it like the other one"], [Rows put in the Schedule table; the separate page removed (`patch_v4.js`)], [Yes, in usability: settings could be read at a glance during the live game],
  [7], [Monitor that refreshed standings _and_ the day in Chrome], ["I want to continue monitoring cash in Chrome, and refresh days in Edge"], [Two separate scripts with separate stop commands], [Yes],
  [8], ["Set Fardo to 0 now" (\~day 1417), with no batch time], ["Fardo already made"], [Admitted the stop was late (batch started 1420.18). From then on, every stop came with its exact window (after X, before Y)], [Process yes. This batch's cost was later recovered by the mainland tick, by luck],
  [9], ["Tick Fardo warehouse for the mainland: positive in every case"], ["Are you sure about the Fardo workaround? Please be thorough and ensure it is the best plan"], [Read the model's routing code. Tested a worst case where the game sends Tyran/Entworpe (or all mainland) orders to Fardo _first_. Gave an in-game check (Fardo "plot shipments")], [Confirmed. Then "Not sure that worked" led to an export check: no shipments yet because Calopeia still had stock; the next export showed 34 + 4, then 226 drums],
  [10], ["Set Sorange to 0 between 1430 and 1436.3"], ["Indicate which direction is better. That is a huge range"], [Explained that any day in the window is identical, because quantity only bites at the next batch start. Recommended the start of the window to avoid a repeat of the Fardo slip], [Yes: set on time, and the 400 batch at 1429.81 was confirmed running],
  [11], [Talked about trucks, warehouses and sales loosely], ["I am confused between items leaving the factory, arriving at the warehouse and shipping from the warehouse, and when we earn the money"], [A four-step explanation with Sorange's actual dates], [Yes: Kevin could read the shipments tables and standings himself],
  [12], [— (outside proposal brought by Kevin)], ["How is this? Do you agree?"], [Simulated it: +\$67k / −\$132k / −\$501k], [Yes: avoided a large downside],
  [13], ["Brief" was often ignored early on], ["Be brief… No essays", "brief!"], [Shorter answers, tables, one recommendation], [Faster decisions in the live game],
  [14], [Day \~1330: "likely 2nd behind ninjas"], [— (not challenged)], [—], [Wrong. A projection about rivals depends on _their_ endgame choices, which we could not see],
)

#line(length: 100%, stroke: 0.5pt + luma(160))

== 7. Hindsight: luck vs judgement

=== Our decisions

#table(columns: (auto, 1fr, 1fr, 1fr),
  table.header([Decision], [Right in expected value?], [Actual outcome], [Luck or judgement]),
  [84/61/15 capacity mix (vs ninjas' 70/84)], [Reasonable; not explicitly compared at day 730], [ninjas earned \~\$3k/day more in mid-game], [Partly luck that the endgame mattered more],
  [Stock build (order point 12000)], [Yes], [Peaked lower than hoped; \~8,000 sales lost at the peak anyway (a capacity limit)], [Judgement],
  [No extra capacity at any point], [Yes. Every test lost money], [—], [Judgement],
  [Sorange serves Sorange only], [Yes, but late], [\~\$11k lost by the delay], [Judgement, late],
  [Rejecting the outside proposal], [Yes (asymmetric downside)], [Demand ran below forecast for weeks after], [Judgement, confirmed],
  [Fardo mainland tick], [Yes], [Sold the Fardo surplus. Fardo lost \~145 of its own sales, but \~370 drums would otherwise have been left over], [Judgement],
  [Early Calopeia and Sorange stops], [Yes at the time: +\$120k at recent demand, −\$73k if 10% higher], [*Demand came in higher.* Two 250-drum Entworpe orders (days 1427 and 1450) and Sorange \~120–150/day. The two skipped 200-drum batches would probably have sold, worth only \~\$40k each (margin \~\$220/drum). We ran out around day 1450 and missed the day-1450 Entworpe order], [Sound judgement; bad luck on demand. Cost about \$80–90k ex post],
  [Late Fardo stop], [Wrong process], [The extra 200 drums sold through the mainland tick, roughly break-even], [Mistake, saved by luck],
  [No mail, no new batch at 1440], [Yes], [—], [Judgement],
)

=== What rivals did differently

#table(columns: (auto, 1fr, 1fr),
  table.header([Team], [What the standings showed], [How it played out]),
  [ninjas2026 (Calopeia 70 / Sorange 84)], [Led us around day 1330. Paid for batches at \~1427 (−\$369k), \~1443 (−\$389k) and \~1451 (−\$419k)], [Late stock arrived after demand had mostly gone. Fell from a close 2nd to 5th, \$0.76M behind],
  [eoq (large capacity bought early)], [Very low cash early, then fast growth from selling stock. Flat by \~day 1435], [Out of stock early in the endgame; 4th],
  [motojay], [Strong sales mid-game. Small late batches (−\$213k at 14:24, −\$210k at 14:37)], [3rd],
  [carmenrebecajanire], [−\$411k batch at \~1436. Filled the day-1450 Entworpe order (+\$287k)], [2nd, \$0.41M behind. Out of stock after 1450],
  [masterplan], [Batches of \~630 and \~600 drums at \~1436–1438], [Likely large leftovers; 6th],
  [motherstockers], [Several late \~\$0.2M batches], [7th],
)

*The deciding factor* was the endgame, not the day-730 capacity choice. We stopped producing roughly when the last drum could still sell. Several rivals kept producing for days after the last useful start. The large Entworpe order on day 1450 went to the teams that still had Calopeia stock, about \$0.3M each, but not enough for anyone to catch us.

#line(length: 100%, stroke: 0.5pt + luma(160))

== 8. Replication guide

=== 8.1 Data routine (each decision point, ideally every \~100 game days and daily in the last 40)

+ From the game, export to `New data\`:
  - *Headquarters → Corporate:* plot demand, plot lost demand, plot cash balance.
  - *Each warehouse:* finished goods inventory (plot inventory), plot shipments.
  - *Each factory:* plot wip.
+ Screenshot every setting screen (factory routes, warehouse serve-region ticks, fulfilment policy).
+ Parse each export:
  ```powershell
  node "Inventory Systems\_simulation\3_day_sim\tools\rd2.js" "Inventory Systems\_simulation\3_day_sim\New data\Demand for each destination region..xlsx" "Inventory Systems\_simulation\3_day_sim\tools\nd10\dem.json"
  ```
  Make the `nd10` folder first. Repeat for cash, the three finished-goods files and the three WIP files.

=== 8.2 Re-basing the simulation

+ Copy `tools\endsim4.js` to `endsim5.js`. Change the `nd9` path to the new folder and set `START`.
+ Type in the new position from the exports:
  - `cash`;
  - `wh` (warehouse stock: Calopeia, Sorange, Fardo);
  - `ships` (each truck: arrival day, warehouse, drums);
  - `fac` (each factory's current batch: start day, size).
+ *Check that no batch started between the cash reading and `START`.* If one did, subtract its cost. This is the error described in §1.
+ Back-test: run from an earlier day and compare simulated with actual warehouse stock for the days you already have.
+ Compare policies on the same scenarios:
  ```powershell
  node -e "const {sim,makeScen}=require('./endsim5.js'); const te=[...Array(400)].map((_,i)=>makeScen(i+5001,{})); const m=p=>te.map(s=>sim(p,s).cash).reduce((a,b)=>a+b)/400; console.log((m({stops:[[[1421,0]],[[1430,0]],[[1421,0]]]})-m({stops:[[[1429,0]],[[1437,0]],[[1421,0]]]}))/1000,'k')"
  ```
  Run this from `tools\`. Repeat with `{mult:0.9}`, `{mult:1.1}` and `{sorLvl:…, farM:…}` set to the recent actual demand.
+ Act only on changes that are positive at recent demand *and* do not lose much if demand moves 10–20% the other way.

=== 8.3 Entering a setting

+ Work out the batch start times from the WIP export: next start = last start + batch size ÷ capacity.
+ Write the window: "after X (the batch you want to keep starts), before Y (the batch you want to skip starts)".
+ Enter it at the *start* of the window. Change *quantity*, not order point.
+ Press ok, reopen the menu, take a screenshot, and check *plot wip*.
+ Log the change in `SCG_decision_log.md`.

=== 8.4 Endgame stop-day method

+ For each factory, list the remaining batch starts and when each would reach the warehouse (start + make time + 7 days by truck).
+ Compare the drums arriving with the demand left after arrival. Demand falls linearly from day 1430 to 0 at 1460, so the demand remaining after day d is (base daily demand) × (1460 − d)² ÷ 60.
+ A batch pays only if nearly all of it will sell. An unsold drum costs about \$1,080; the margin on a sold one is only about \$220.
+ Check mail. In our game it never paid back at the end.
+ Tick spare warehouses (Fardo here) to serve other regions as a last resort, so surplus stock can still sell.

=== 8.5 Monitors

- *Chrome*, on the game page with the Overall Team Standing window open: F12 → Console → paste `standings_monitor.js`. If Edge or Chrome blocks pasting, type `allow pasting` first. Use `scgShow()`, `scgCSV()` and `scgStop()`.
- *Edge*, on the main map page: F12 → Console → paste `edge_day_refresh.js`. Stop with `scgDayStop()`.

#line(length: 100%, stroke: 0.5pt + luma(160))

== 9. Lessons

=== If we played again (updated)

+ Double-check every entered setting on screen and read each route back after pressing ok.
+ Set the Sorange warehouse to serve only Sorange from day 790.
+ Settle the facts first: 7-day trucks, what the export columns mean, the 1-day order expiry.
+ Compare capacity mixes explicitly at day 730, including a 70/84-type mix and eoq's big-capacity, low-stock approach.
+ Give Fardo slightly more capacity (+2), which tested as a low-risk gain.
+ Start the Calopeia stock build earlier (\~day 1010) if the planner confirms it.
+ Take small, low-risk gains instead of only acting above \$80k.
+ Never call a plan "optimal". Report expected value with a range, and note what other teams can do differently.
+ *New: give every stop with its batch-start window* (after X, before Y) and set it at the start of the window. The Fardo stop missed by 0.2 days.
+ *New: re-check the model's starting position* against the exports, especially batch payments just after the cash reading.
+ *New: tick a spare warehouse to serve other regions* as a last resort before its surplus becomes stranded. Fardo's tick was worth about \$0.3M+, and could have been set earlier.
+ *New: in the last \~30 days, keep a little stock for big Entworpe orders.* A 250-drum order is worth \~\$0.3M and went to every rival with Calopeia stock on day 1450.
+ *New: model the 1-day order wait.* It explains the cash jumps and makes short stock-outs cheaper than the model assumed.
+ *New: run the standings monitor from mid-game, not only at the end.* Batch payments, truck arrivals and stock-outs of rivals are readable from cash alone.

=== Working with an AI analyst

*Reliable:*

- parsing exports;
- building and re-running a simulation fast;
- deterministic arithmetic: batch timing, costs, interest;
- reading patterns in long standings logs;
- writing small tools (parser, planner patch, monitors).

*Overclaimed:*

- early estimates stated with more confidence than the evidence supported ("a few lost sales", "eoq holds low stock", "optimal");
- rival projections ("likely 2nd");
- a unit conversion (60 s ≈ 10 game days);
- one absolute projection that rested on a mis-set starting cash.

*Checks that caught the problems:*

- asking "where exactly?" and "are you sure?";
- demanding a cross-check of all scenarios with stress cases;
- sending fresh exports and comparing them with what was predicted;
- screenshots of every setting;
- asking for the mechanism behind a number ("what could explain −\$419k?").

*Habits that helped:*

- Ask for *one recommendation with its range and its worst case*, not a menu.
- Ask for *exact windows* for any timed action.
- Keep a *decision log* with reasons and corrections. It made this report possible and kept the analyst honest.
- When an answer depends on code, ask the analyst to *read the code* (for example the routing logic), not to recall it.

