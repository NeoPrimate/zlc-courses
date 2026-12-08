// Supply Chain Game: what we did, and what we should have done.
// Every number, table and plot comes from assets/, written by the notebooks in analysis/.
// Rebuild: uv run build.py   (see README.md)

#set document(title: "Supply Chain Game: what we did, what we should have done", author: ("Manyara Kevin Omenyi", "Fabian Hernandez", "Vladimir Borel"))
#set page(paper: "a4", margin: (x: 1.8cm, y: 2cm), numbering: "1")
#set text(font: ("Helvetica", "Arial", "Liberation Sans", "DejaVu Sans"), size: 10pt, lang: "en")
#set par(justify: false, leading: 0.6em)
#set heading(numbering: "1.")
#show heading.where(level: 1): set text(size: 14pt)
#show heading.where(level: 1): set block(above: 1.6em, below: 0.9em)
#show heading.where(level: 2): set text(size: 11pt)
#set list(spacing: 0.6em)
#set table(stroke: 0.5pt + gray, inset: 4pt, fill: (x, y) => if y == 0 { luma(228) })
#show table: set text(size: 7.5pt)
#show table.cell.where(y: 0): strong
#show figure.where(kind: table): set figure.caption(position: top)
#show figure.where(kind: table): set block(breakable: true)
#show figure: set block(above: 1.2em, below: 1.2em)
#show raw: set text(size: 8.5pt)

#let RP = json("../assets/data/report.json")
#let RS = json("../assets/data/roll_sim.json")
#let P = json("../assets/data/plan_sim.json")
#let R = json("../assets/data/reconstruction.json")
#let L = json("../assets/data/location.json")
#let tbl(name, caption) = figure(include "../assets/tables/" + name + ".typ", kind: table, caption: caption)
#let fig(name, caption, width: 100%) = figure(image("../assets/figures/" + name + ".svg", width: width), caption: caption)
// two bullets under every plot and table: what it shows, why it supports the claim
#let why(shows, supports) = block(fill: luma(244), inset: 8pt, radius: 3pt, width: 100%, breakable: false)[
  #set align(left)
  - *Shows:* #shows
  - *Supports the claim:* #supports
]

#align(right)[Manyara Kevin Omenyi \ Fabian Hernandez \ Vladimir Borel]
#align(center)[
  #text(size: 18pt, weight: "semibold")[What we did, and what we should have done] \
  Supply Chain Game, team leanmachine · days 730–1460
]

- Part 1: what we did, region by region, and where it went wrong.
- Part 2: what we should have done, tested in the game simulator on the actual demand.
- Every claim has a plot or a table, with two bullets under it: what it shows, and why it supports the claim.
- Final cash: #R.final_full. Our settings in the simulator, on actual demand: #P.ours_act_sim.
- Sources: the game exports, the transaction history, the team's planner (`data/scg_planner_3day.v4.html`), and the analyses in `docs/summary.pdf` and `docs/reconstruction.pdf`.
- No plan here is called optimal: the best reference is the *hindsight plan*, which knows all demand in advance.

= What we did <part1>

== The planner chose our network <sec_planner>

- Our builds and first settings came from the team's browser planner, not from the MILP.
- The planner is a simulation search: it scored about #P.pl_networks networks in its own simulator, then compared the best with a hand-set preset.
- It chose the preset: Sorange factory #P.pl_sor_cap, Fardo factory #P.pl_far_cap, Tyran and Entworpe served from the Calopeia warehouse.
- The preset scored #P.pl_preset_gain more than the planner's own search, which did not serve Fardo at all.

#tbl("planner_plans", [The planner's plans and our settings: end cash in the planner's simulator and in the game simulator.]) <tbl_planner_plans>
#why[
  the preset scored #P.pl_own in the planner's simulator, the planner's own search #P.pl_search_own\; our settings followed the preset's network with Calopeia +#P.our_cal_add added.
][
  the network we built (Sorange #P.pl_sor_cap, Fardo #P.pl_far_cap, no Tyran or Entworpe warehouse) is the preset's, row for row.
]

#tbl("planner_options", [The planner's search: the best network with each option of each region (its own simulator).]) <tbl_planner_options>
#why[
  for each region, the best end cash the search found with each option: a Fardo factory scored #P.pl_far_fac_vs_none against not serving Fardo.
][
  the search alone would not have built in Fardo: the Fardo factory came from the preset, not from the search.
]

== Demand: one model per region, fitted on days up to 730 <sec_fit>

- Calopeia: a sinusoid with a 365-day period.
- Sorange: a straight line (the planner fitted it from day #P.pl_fit_from, the MILP from day 640).
- Tyran and Fardo: a constant level.
- Entworpe: 250-drum orders on a share of days.
- All regions: demand falls linearly to 0 from day 1430 to 1460.

#tbl("forecast_formulas", [Demand models and fitted formulas (MILP): on days up to 730, refitted in hindsight, and the wind-down.]) <tbl_formulas>
#why[
  the day-730 formula for each region next to the same model refitted on days 731–1430.
][
  the model shapes held in hindsight\; what changed were the fitted numbers, most of all Sorange's slope and Entworpe's order rate.
]

#tbl("planner_forecast", [Demand over days 731–1460 (drums): the planner's forecast, the MILP's day-730 forecast, actual.]) <tbl_planner_forecast>
#why[
  Sorange: planner #P.pl_sor_planner, MILP #P.pl_sor_milp, actual #P.pl_sor_actual\; Entworpe: planner #P.pl_ent_planner, actual #P.pl_ent_actual.
][
  the two forecasts agree on Calopeia, Tyran and Fardo\; they differ on Sorange, and both are low on Entworpe.
]

== Noise: assumed constant, region by region <sec_noise>

- Team's statement: we took the noise (σ of daily demand) as constant in every region.
- The planner file models noise differently: σ = k·√level, with k #RP.k_pl_min–#RP.k_pl_max from its order sizes.
- Fitted on the data, σ stayed nearly constant in Calopeia, Tyran and Fardo, and grew with the level in Sorange.

#tbl("report_noise", [Noise per region: the team's assumption, the planner's model, and fits on data up to day 730 and up to day #RP.t_last (last decision day). k: σ = k·√level.]) <tbl_noise>
#why[
  constant σ from day 730 to day #RP.t_last: Calopeia #RP.sig730_cal → #RP.sigend_cal, Tyran #RP.sig730_tyr → #RP.sigend_tyr, Fardo #RP.sig730_far → #RP.sigend_far, Sorange #RP.sig730_sor → #RP.sigend_sor.
][
  constant σ was right for Calopeia, Tyran and Fardo\; for Sorange it was not: σ grew about as fast as √level (k #RP.k730_sor → #RP.kend_sor).
]

#fig("recon_volatility", [Demand volatility σ (drums/day) with data up to each decision day.]) <fig_volatility>
#why[
  each dot uses only the data known on that decision day: Sorange σ = k·√level rose from #R.sor_sigma_first to #R.sor_sigma_last\; the others stayed within #R.oth_sigma_min–#R.oth_sigma_max.
][
  refitting the noise as we went would have changed only Sorange's σ.
]

== Safety stock: what our order points imply <sec_ss>

- We set order points R per lane\; no worksheet of z, σ and lead time is documented.
- Here each order point is turned back into the safety factor z it implies: z = (R − expected demand over the lead time) ÷ (σ·√lead time).
- Lead time L = truck days + batch time (Q ÷ capacity)\; demand from the forecast refitted on the day the order point was set.
- Tyran and Entworpe had no warehouse: their safety stock was the Calopeia warehouse's.

#tbl("report_safety_stock", [Our order points (transaction history, lasting at least 5 days) and the safety factor z each implies, with constant σ and with the planner's σ. Calopeia warehouse: Calopeia, Tyran and Entworpe demand.]) <tbl_ss>
#why[
  Calopeia R #RP.ss_cal_731_r implies z #RP.ss_cal_731_z, then #RP.ss_cal_1111_r implies #RP.ss_cal_1111_z\; Sorange #RP.ss_sor_804_r implies #RP.ss_sor_804_z\; Fardo #RP.ss_far_791_r implies #RP.ss_far_791_z.
][
  Calopeia's and Sorange's order points imply z far above any service-level rule: they were set to keep the factories running, not from z·σ·√L\; Fardo's (z #RP.ss_far_791_z) is the only one of the size such a rule gives.
]

== Every decision, every region <sec_decisions>

#tbl("report_decisions", [Every decision for every region: ours (transaction history, settings lasting at least 5 days), the planner's preset, the MILP plan once (day 730) and re-planning every 30 days (Part 2). "flat out": order point raised so the factory never waits. Shipping: trucks on every lane.]) <tbl_decisions>
#why[
  for each region: warehouse, factory capacity, which warehouses serve it, which factory supplies it, order points, batch sizes, shipping and stop day.
][
  the differences behind Part 1's mistakes and Part 2's gains are visible row by row: Sorange capacity, the Tyran and Entworpe warehouses, Calopeia capacity, order points.
]

== Mistake: the Sorange slope <sec_sorange>

- The planner fitted Sorange's line on days #P.pl_fit_from–730 only: slope #RP.sor_b_pl ± #RP.sor_ci_pl drums/day per day (95% range).
- The MILP's fit from day 640 gave #RP.sor_b_milp ± #RP.sor_ci_milp\; the hindsight slope (days 731–1429) was #RP.sor_b_hs ± #RP.sor_ci_hs.
- By day 1429 that is #RP.sor_lvl_pl_end drums/day (planner), #RP.sor_lvl_milp_end (MILP), #RP.sor_lvl_hs_end (hindsight line).
- Refitted with the data known each day, the slope stayed within 10% of the hindsight slope from day #RP.sor_first_close on.

#fig("report_sorange_slope", [Left: Sorange demand and the day-730 lines. Right: the slope refitted on data up to each day, with its 95% range.]) <fig_sorange>
#why[
  left: the planner's line (red) ends lowest of the three\; right: the planner's slope had a 95% range from almost 0 to twice its value, and the refitted slope settles near the hindsight slope early.
][
  the shape (a line) was right and the slope was knowable early: the mistake was fitting on #RP.sor_n_pl days and not refitting.
]

== Mistake: the Entworpe order rate <sec_entworpe>

- On day 730, 250-drum orders had come on #RP.ent_p_730 of days (± #RP.ent_p_730_ci, 95% range).
- Over days 731–1429 they came on #RP.ent_p_hs of days.
- Cumulative demand: #RP.ent_tot_act drums actual against #RP.ent_tot_milp forecast (MILP) and #RP.ent_tot_pl (planner): #RP.ent_orders_act orders against #RP.ent_orders_milp expected.
- The refitted rate was already #RP.ent_p_1000 by day 1000.

#fig("report_entworpe_cumulative", [Left: Entworpe cumulative demand since day 731, actual vs the day-730 forecasts. Right: the daily rate of 250-drum orders refitted on data up to each day.]) <fig_entworpe>
#why[
  left: the actual curve climbs faster than both forecasts, #RP.ent_gap_1200 drums ahead by day 1200 and #RP.ent_gap_end by the end\; right: the rate refitted each day moves up to about #RP.ent_p_hs.
][
  the underestimate was consistent and visible in the data as it came in\; no setting was changed for Entworpe, which shared the Calopeia warehouse's stock.
]

== Where and why we lost sales <sec_lost>

- Lost demand is in the game exports up to day #RP.lost_last: #RP.lost_total drums from day 731, #RP.lost_total_last of them from day 1201.
- Fardo, days 731–819: everything lost (#RP.lost_far_731): its factory came online on day #RP.far_online and the Calopeia factory never shipped to it.
- Fardo afterwards: #RP.lost_far_820 then #RP.lost_far_1001 and #RP.lost_far_1201 lost: #RP.far_cap drums/day of capacity for about #RP.far_dem_820 drums/day of demand.
- Continent, days 1001–1200: nothing lost\; capacity #RP.cont_cap_1001 drums/day against demand #RP.cont_dem_1001.
- Continent, days 1201–#RP.lost_last: #RP.cont_dem_1201 drums/day of demand against #RP.cont_cap_1201 of capacity\; Calopeia #RP.lost_cal_1201, Sorange #RP.lost_sor_1201, Tyran #RP.lost_tyr_1201, Entworpe #RP.lost_ent_1201 lost.

#tbl("report_lost", [Lost drums per region and period (game exports to day #RP.lost_last), with the demand and the factory capacity of the network that supplies the region (continent: Calopeia + Sorange factories\; Fardo: Fardo factory).]) <tbl_lost>
#why[
  losses are large exactly where demand per day exceeds capacity per day: Fardo all game, the continent from day 1201\; Entworpe loses the largest share there (#RP.lost_ent_1201).
][
  the large losses came from too little capacity\; only the small ones in days 820–1000 (Calopeia #RP.lost_cal_820, Sorange #RP.lost_sor_820, Tyran #RP.lost_tyr_820, Entworpe #RP.lost_ent_820), with continental capacity above demand, are stock-outs that more safety stock could have prevented.
]

#fig("report_capacity_demand", [Demand (30-day mean) against the factory capacity online, with lost drums per 30 days (game exports to day #RP.lost_last). Left: Sorange alone. Middle: the continent. Right: Fardo.]) <fig_capacity>
#why[
  Sorange demand passed its factory's #RP.sor_cap drums/day on day #RP.sor_over_day\; the continent passed Calopeia + Sorange capacity (#RP.cont_cap_end drums/day) on day #RP.cont_over_day\; Fardo's demand sat above #RP.far_cap all game.
][
  a factory running flat out cannot hold safety stock: a better σ for Sorange would not have saved those sales\; more capacity, earlier, would.
]

== Mistake: Calopeia capacity on top of order points that never stop <sec_calopeia>

- We added #P.our_cal_add drums/day in Calopeia on day #P.our_cal_add_day\; neither the planner nor the MILP did on day 730.
- With the preset's Calopeia order point of #P.pl_cal_r, the factory never stops: the extra capacity pays only if demand is high enough to take it.

#tbl("planner_bridge", [From the planner's preset to our settings, one layer at a time, on three demand sets.]) <tbl_bridge>
#why[
  our builds added #P.pl_layer1_test on the day-730 scenarios and #P.pl_layer1_act on actual demand, but #P.pl_layer1_psc on the planner's own, lower forecast, where #P.pl_layer1_left_psc drums were left unsold.
][
  the Calopeia addition was a bet on high demand: it paid because demand turned out high, not because the plan we had said so.
]

= What we should have done <part2>

- Plan from what was known on each day, not only on day 730: refit the trend, refit the noise, re-solve the MILP, recompute order points.
- Tested here: the MILP re-solved every 30 or 90 days on the data known then, its plan turned into game settings, scored in the game simulator on actual demand (mean of 20 order splits).
- Two ways to re-solve on day t: from day 730 with the past re-optimised on actual demand (sections 2.1–2.3), or from the state the simulation actually reached on day t (section 2.4).
- Builds already made are kept at each re-solve\; a build takes effect only from the re-plan day on.
- Order points: R = demand over the lead time + z·σ·√L, σ refitted on each re-plan day (Sorange σ = k·√level), z chosen once on day 730.
- Stop days: tuned on the last re-plan day (day #RS.roll_last30), on 40 scenarios from that day's forecast and noise.

== Re-planning every 30 days from a re-optimised past beats every plan made once <sec_roll>

- Re-planning every 30 days: #RS.r30_cash, #RS.r30_vs_ours against our final cash in the game (#RS.ours_cash).
- The same MILP planned once on day 730: #RS.oncez_cash (#RS.oncez_vs_ours)\; re-planning added #RS.roll_gain over it.
- The planner's preset: #RS.preset_cash (#RS.preset_vs_ours).
- Hindsight ceiling (all demand known on day 730): #RS.hs_cash (#RS.hs_vs_ours).
- Caveat: "ours" is the game's result\; every other row is the game simulator. Replaying our own settings, the simulator gives #RS.replay_cash (#RS.sim_bias above the game), so part of each gap is the simulator, not the plan.

#fig("roll_ladder", [End cash on day 1460. Red: our final cash in the game. Others: actual demand, game simulator (mean of 20 order splits). Grey: plans made once on day 730. Blue: re-planning from a re-optimised past. Light blue: re-planning from the simulated state (section 2.4). Green: hindsight ceiling.]) <fig_roll_ladder>
#why[
  the preset ends below our game result (#RS.preset_vs_ours)\; the MILP made once ends above it (#RS.oncez_vs_ours), the three re-planning rows from a re-optimised past higher still\; the hindsight plan ends highest.
][
  re-planning with the data as it came in adds #RS.roll_gain over the same MILP made once\; the MILP-once gap to us (#RS.oncez_vs_ours) is smaller than the simulator's own bias (#RS.sim_bias).
]

#tbl("roll_ladder", [The variants side by side: capacity at the end (drums/day), warehouses built, build spend, lost drums, drums left on day 1460, end cash on actual demand. Our row: the game (final cash, lost drums from the exports)\; other rows: game simulator.]) <tbl_roll_ladder>
#why[
  lost drums: ours #RS.ours_lost, MILP once #RS.oncez_lost, re-plan every 30 days #RS.r30_lost, hindsight #RS.hs_lost\; build spend #RS.ours_spend (ours) against #RS.r30_spend (re-plan).
][
  re-planning spent more on builds and recovered it in sales: fewer lost drums is where the cash came from.
]

== What re-planning changes, region by region <sec_roll_regions>

- Sorange factory: grown in steps as the slope was refitted (#RS.r30_sor_builds), #RS.r30_sor drums/day against our #RS.ours_sor.
- Fardo factory: #RS.r30_far drums/day against our #RS.ours_far: a little more capacity where demand sat above it all game.
- Calopeia factory: no addition (#RS.r30_cal drums/day) against our +#P.our_cal_add.
- Tyran and Entworpe: a warehouse each from day 730 (#RS.r30_wh)\; we served them from Calopeia.
- Stop days: Calopeia #RS.r30_stop_cal, Sorange #RS.r30_stop_sor, Fardo #RS.r30_stop_far.

#fig("roll_capacity", [Factory capacity online over time per variant, against the region's demand (30-day mean). Left to right: Calopeia, Sorange, Fardo.]) <fig_roll_capacity>
#why[
  Sorange: the re-planning line (blue) rises in steps until day #RS.r30_sor_last_build\; ours (red) stays at #RS.ours_sor\; the hindsight line (green) ends at #RS.hs_sor.
][
  re-planning would have corrected the Sorange slope mistake of Part 1 with capacity, by day #RS.r30_sor_last_build, using only the data known then.
]

- Every decision for every region, ours against re-planning: @tbl_decisions (Part 1), first and last columns.

#why[
  last column against the first: warehouses in Tyran and Entworpe, more Sorange and Fardo capacity, no Calopeia addition, order points mostly flat out, earlier stops.
][
  every decision type but shipping changes in at least one region: re-planning is not one fix but the same rule (refit, re-solve) applied to all of them.
]

== Recalculating safety stock: z, and refitted σ <sec_roll_ss>

- z was chosen on day 730 on 40 scenarios (grid #RS.z_grid): z #RS.z did best (#RS.z_best_cash), the largest z worst (#RS.z_worst_cash).
- With σ refitted at each re-plan against σ kept constant (the team's assumption), end cash differs by #RS.noise_gain.
- The reason: on #RS.op_flat_share of the active lane settings the plan ran the factory flat out (#RS.op_finite finite order points out of #RS.op_active).

#tbl("roll_z", [Safety factor z chosen on day 730: the MILP plan made once, end cash on 40 day-730 scenarios.]) <tbl_roll_z>
#why[
  end cash moves by #RS.z_spread across the grid\; it falls as z rises above #RS.z.
][
  the usual service-level values (1.65, 2.33) would have cost money here: z should be chosen by simulating the game, not from a service-level table.
]

#tbl("roll_orderpoints", [Order points of re-planning every 30 days, per lane and re-plan day. "flat out": the factory never waits\; "off": lane not used.]) <tbl_roll_op>
#why[
  finite order points appear on a few re-plan days only (most on Fardo's lane and on Sorange's lanes early on)\; elsewhere the plan keeps factories running.
][
  when a factory runs flat out, σ does not enter the order point: refitting the noise could not change much, which is why Sorange's growing σ cost little, as Part 1 found with capacity.
]

== Re-planning from where the game actually stands <sec_state>

- Sections 2.1–2.3 re-solve from day 730: the MILP re-optimises the days already played on the actual demand, as if they had been played perfectly.
- Here instead, on each re-plan day t: simulate the settings so far to day t on that order split, read the state (stock, goods on trucks and in production, capacity and warehouses built or ordered, cash), and re-solve the MILP from it.
- Each of the #RS.n_splits order splits has its own chain of re-plans\; each is scored on its own split.
- Two versions: z fixed at #RS.z\; z and Q re-tuned on each re-plan day (z in #RS.z_grid, three batch-size sets), on 10 paths drawn from that day.
- Changes the from-state plans needed to run in the game: keep a lane on when the plan ships nothing for its first 10 days\; run a factory flat out if the plan needs it at full capacity within 30 days\; among plans within the MILP's 0.2% tolerance, produce as early as possible.
- Result: #RS.stf_cash with z fixed, #RS.stt_cash re-tuned, against #RS.r30_cash from a re-optimised past: #RS.stf_vs_r30 and #RS.stt_vs_r30.
- Neither version beat the re-optimised past on any split (#RS.stf_beats_r30 and #RS.stt_beats_r30 of #RS.n_splits)\; re-tuning z and Q added #RS.state_tune_gain.

#tbl("roll_state_stock", [Drums on hand on each re-plan day: what the re-optimised past planned, and what the simulation reached (mean of the order splits, z fixed).]) <tbl_state_stock>
#why[
  on day 790 the re-optimised past had #RS.stock790_old drums on hand, the simulation #RS.stock790_sim (with #RS.pipe790_sim on the way)\; on later re-plan days the simulated stock is higher.
][
  reacting to the empty warehouses of day 790, the from-state MILP ordered +#RS.sor790_stf drums/day of Sorange capacity on days 790–819 against +#RS.sor790_r30: #RS.stf_spend_extra more in builds, Sorange #RS.stf_sor drums/day at the end against #RS.r30_sor.
]

#tbl("roll_state_choices", [z and Q re-tuned on each re-plan day after day 730: how often each value was chosen (all order splits).]) <tbl_state_choices>
#why[
  z #RS.stt_z_mode was chosen most (#RS.stt_z_mode_share of #RS.stt_n_choices re-plans), and a z above #RS.z in #RS.stt_z_above\; Q mostly stayed at Calopeia 200, Sorange 400, Fardo 200.
][
  the best z changes from one re-plan to the next, so re-tuning it pays (#RS.state_tune_gain)\; but it does not make up for the from-state plans' extra builds and lost drums (#RS.stt_lost against #RS.r30_lost).
]

- What this shows: re-solved from the true state, with the same translation into settings, the MILP over-reacted to the day-790 stock-out and over-built Sorange.
- What it does not settle: why the from-state settings also lose more drums despite more capacity\; not attributed here.

== The same result with the MILP alone <sec_replan_milp>

- A separate test, MILP only (no simulator): plans scored on hindsight demand, re-planned every #L.replan_every days.
- Re-planning recovered #L.replan_delta_range of the #L.replan_gap_total gap between planning once and the hindsight plan (#L.replan_share_range).

#tbl("replan", [MILP only: build actions, capacity, end cash on hindsight demand per re-planning frequency (from `docs/summary.pdf`).]) <tbl_replan>
#why[
  every frequency beats planning once\; every 30 days #L.replan_30_delta, every 120 days #L.replan_120_delta.
][
  two methods (MILP on hindsight demand, simulator on actual demand) agree that re-planning pays.
]

#fig("replan_capacity", [MILP only: Sorange and Fardo capacity over time per re-planning frequency.]) <fig_replan_capacity>
#why[
  Sorange ends between #L.replan_sor_range drums/day, Fardo #L.replan_far_range\; the last build is made on day #L.replan_last_build_day.
][
  the re-planned builds all come early: the information that mattered (Sorange's slope) was there by day 1000.
]

#tbl("forecast_backtest", [Forecast bias (%) over the 90 days after each re-plan day: (forecast − actual) ÷ actual\; negative = too low (from `docs/summary.pdf`).]) <tbl_backtest>
#why[
  mean bias per region: Calopeia #L.bt_cal_mean, Sorange #L.bt_sor_mean, Tyran #L.bt_tyr_mean, Fardo #L.bt_far_mean, Entworpe #L.bt_ent_mean (mean absolute #L.bt_ent_mean_abs).
][
  the refitted forecasts were close for every region but Entworpe, whose demand comes in rare 250-drum orders: there, even a refitted forecast stays uncertain.
]

== Planning is not enough: the plan must be translated to settings <sec_translate>

- The MILP's value assumes perfect execution\; the game has batches, trucks and noise.
- Turning the day-730 plan into game settings cost #P.rung1 without noise, #P.rung2 more with noise.

#tbl("sim_ladder", [From the MILP's value to our final cash, step by step, in the game simulator (from `docs/reconstruction.pdf`).]) <tbl_sim_ladder>
#why[
  rows 1–2: the plan as settings reaches #P.plan_sim on day-730 scenarios, far below the MILP's own value.
][
  any plan, re-planned or not, must be scored in a simulator of the game rules before it is trusted: the MILP alone overstates it.
]

== What is still missing: the gap to the hindsight ceiling <sec_gap>

- Re-planning every 30 days ends #RS.gap_to_hs below the hindsight plan\; our final cash in the game ends #RS.ours_to_hs below.
- Re-planning every 90 days ended #RS.r90_cash, 30 days #RS.r30_cash: in the simulator, more frequent re-planning did not add more (#RS.freq_gain for 30 days).
- Re-solving from the simulated state, and re-tuning z and Q, did not close the gap: both ended lower (section 2.4).

- The gap, on the ladder: @fig_roll_ladder and @tbl_roll_ladder, re-planning rows (blue) against the hindsight row (green).

#why[
  re-planning closes #RS.roll_gain of the distance from the plan made once toward the ceiling, and #RS.gap_to_hs remains.
][
  the rest of the gap is what the data could not yet show: the hindsight plan knows every region's demand level from day 730\; no plan from the data known then could close it entirely.
]

== Summary: what we should have done, decision by decision

- Sorange factory: build in steps, refitting the slope every 30 days (#RS.r30_sor drums/day by day #RS.r30_sor_last_build), not #RS.ours_sor once.
- Fardo factory: #RS.r30_far drums/day, not #RS.ours_far.
- Calopeia factory: no addition\; the +#P.our_cal_add was a bet on demand that the plan did not support.
- Tyran and Entworpe: a warehouse each.
- Order points: from z·σ·√L with σ refitted, z chosen by simulation (#RS.z here), or flat out where the factory is short of capacity.
- Stop days: tuned in the simulator on the last re-plan day's scenarios.
- Process: refit, re-solve, simulate, every 30 to 90 days\; never trust a plan's own value without the simulator.
- Re-solving from the true state needs care: here, reacting to one day of empty warehouses led to over-building (section 2.4).
