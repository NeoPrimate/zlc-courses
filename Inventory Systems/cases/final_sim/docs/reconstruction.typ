// Reconstruction: from the MILP plan to our actual plan and result.
// Every number, table and plot comes from assets/, written by analysis/reconstruction.ipynb.
// Rebuild: uv run build.py   (see README.md)

#set document(title: "Supply Chain Game: from the MILP plan to our result", author: ("Manyara Kevin Omenyi", "Fabian Hernandez", "Vladimir Borel"))
#set page(paper: "a4", margin: (x: 1.8cm, y: 2cm), numbering: "1")
#set text(font: ("Helvetica", "Arial", "Liberation Sans", "DejaVu Sans"), size: 10pt, lang: "en")
#set par(justify: false, leading: 0.6em)
#set heading(numbering: "1.")
#show heading.where(level: 1): set text(size: 14pt)
#show heading.where(level: 1): set block(above: 1.6em, below: 0.9em)
#show heading.where(level: 2): set text(size: 11pt)
#set list(spacing: 0.6em)
#set table(stroke: 0.5pt + gray, inset: 4pt, fill: (x, y) => if y == 0 { luma(228) })
#show table: set text(size: 8pt)
#show table.cell.where(y: 0): strong
#show figure.where(kind: table): set figure.caption(position: top)
#show figure: set block(above: 1.2em, below: 1.2em)
#show raw: set text(size: 8.5pt)

#let R = json("../assets/data/reconstruction.json")
#let P = json("../assets/data/plan_sim.json")
#let tbl(name, caption) = figure(include "../assets/tables/" + name + ".typ", kind: table, caption: caption)
#let fig(name, caption, width: 100%) = figure(image("../assets/figures/" + name + ".svg", width: width), caption: caption)
#let how(body) = block(fill: luma(244), inset: 8pt, radius: 3pt, width: 100%, breakable: false)[
  #set align(left)
  #text(weight: "bold")[How to read]
  #body
]
#let floating(body) = place(auto, float: true, clearance: 1.5em, block(width: 100%, body))

#align(right)[Manyara Kevin Omenyi \ Fabian Hernandez \ Vladimir Borel]
#align(center)[
  #text(size: 18pt, weight: "semibold")[From the MILP plan to our result] \
  Supply Chain Game, team leanmachine · days 730–1460
]

- This document rebuilds how the MILP's day-730 plan became our actual plan, and how our plan became our final cash.
- Every model score uses the *day-730 forecast*: what we knew when we decided. No hindsight demand.
- It uses *primary sources only*: the transaction history, the game exports and the game parameters (@tbl_sources).
- One exception, labelled where used: the team's statement on demand volatility (@sec_vol).
- The MILP (`analysis/location_model.py`) is the measuring tool here, not a source of history.
- Anything that cannot be documented is listed under Gaps (@sec_gaps), not guessed.

= Bottom line <sec_bottom>

- The MILP's day-730 plan: #R.model_fc on the day-730 forecast.
- Our builds, scored by the same model on the same forecast: #R.ours_fc.
- *Plan ladder* (our builds vs the MILP plan): #R.plan_total_fc (@sec_plan).
- *Operations ladder* (our builds in the model → our real #R.final): #R.ops_total (@sec_ops).
  - Actual daily demand instead of the forecast: #R.demand_step (#R.ours_act).
  - Then actual vs the model: sales #R.ops_sales, production #R.ops_production, holding #R.ops_holding, interest #R.ops_interest, residual #R.ops_residual.
- At every period end with export data, we held #R.pipe_min–#R.pipe_max more drums in stock, on trucks and in production than the model.
- The cash gap was largest on day #R.gap_peak_day (#R.gap_peak) and ended at #R.gap_act_total on day 1460.
- *Simulated ladder* (@sec_sim): the MILP plan turned into game settings (#P.plan_actions settings changes) and run in a simulation of the game on day-730 scenarios: #P.plan_sim. Our settings (#P.our_actions changes): #P.ours_sim (#P.plan_vs_ours).
  - From the MILP's #P.milp to the plan's settings: #P.rung1 without noise, #P.rung2 more with the day-730 noise.
  - The simulator, with our settings on actual demand: #P.ours_act_sim\; the real game: #P.final (#P.game_vs_sim).
- *The team's planner (HTML)*, run as on day 730 (@sec_planner): it chooses its Sorange + Fardo preset, #P.pl_test on the day-730 scenarios. Our settings: #P.pl_ours_vs_pre_test against it, most of it from our builds (Calopeia +#P.our_cal_add and build times: #P.pl_layer1_test).
- Sorange volatility, from data up to each decision day: σ rose from #R.sor_sigma_first to #R.sor_sigma_last drums/day\; the other regions stayed between #R.oth_sigma_min and #R.oth_sigma_max (@sec_vol).

= Sources and coverage <sec_sources>

#tbl("recon_sources", [Primary sources used, and the days each one covers.]) <tbl_sources>

- The model is scored on two kinds of demand:
  - the *day-730 forecast*: the models fitted on days up to 730, smooth\;
  - *actual demand*: the real daily demand from the export, noise included.
- Game parameters (price, costs, lead times) come from the Parameters page and menus (`network.ipynb`).

= Plan ladder: the MILP plan → our builds <sec_plan>

- Start: the MILP's day-730 plan. End: our builds as the transaction history records them.
- Each rung changes one documented difference\; the model then re-optimises operations and scores the result on the day-730 forecast.
- The ladder splits the difference into parts. It is *not* the order in which we decided: that order is not documented.
- The order matters where changes interact, so @tbl_shapley also gives each change's average effect over all 24 orders.

#floating[
  #fig("recon_plan_ladder", [Plan ladder: the MILP plan to our builds, end cash in the model on the day-730 forecast.]) <fig_plan_ladder>
  #how[
    - First bar: the MILP plan (#R.model_fc). Last bar: our builds (#R.ours_fc).
    - Red bars lose cash, green bars gain it.
    - Biggest losses: no Tyran or Entworpe warehouses (#R.step2) and Sorange 61.02 instead of 82.7 (#R.step3).
    - Calopeia +14.05 won back #R.step5.
  ]
]

#tbl("recon_plan_ladder", [Plan ladder, one documented difference at a time, scored on the day-730 forecast. Evidence: transaction-history day.]) <tbl_plan_ladder>

- 2 Sorange steps instead of 8: #R.step1. The simplification cost almost nothing.
- Without the Tyran and Entworpe warehouses: #R.step2.
- Sorange 61.02 on day 730 instead of 73.2 + 9.5 on day 920: #R.step3.
- Fardo 15.0 instead of 15.7: #R.step4.
- Calopeia +14.05 on day 770.92 (the MILP added none): #R.step5.

#tbl("recon_shapley", [Each change's effect on the day-730 forecast: in the ladder order, averaged over all 24 orders, and the range across orders (\$k).]) <tbl_shapley>

- Warehouses and Fardo barely depend on the order: warehouses #R.shap_W_range, Fardo #R.shap_F_range.
- Sorange and Calopeia interact strongly: Sorange #R.shap_S_range, Calopeia #R.shap_C_range.
- In the model, the Calopeia addition pays most when Sorange capacity is small, and least when it is large.
- Averaged over all orders: warehouses #R.shap_W, Sorange #R.shap_S, Calopeia #R.shap_C, Fardo #R.shap_F.

= Operations ladder: our builds in the model → our final cash <sec_ops>

- Start: our builds in the model on the day-730 forecast, #R.ours_fc.
- Rung 1, actual demand: the same builds on actual daily demand, #R.ours_act (#R.demand_step).
- Then actual vs the model on actual demand, period by period, with cash-flow accounting:
  - *sales:* drums sold (demand − lost demand export) × #R.sale_net (price − same-region fulfilment)\;
  - *production:* drums made (batch starts in the WIP export) × \$1,075 (production + truck), plus \$1,500 per batch. The model pays #R.make_model a drum\;
  - *holding:* warehouse stock (export) × \$100 a year\;
  - *interest:* 10% a year on the cash gap itself\;
  - *residual:* everything else, and any item without export data in that period.
- Period ends: days #R.bounds (export coverage and documented check days).
- The export's cash for day d is the start of day d\; it is compared with the model's end of day d − 1. Both start at the same cash and stock (#R.start_stock drums) on day 730.

#floating[
  #fig("recon_ops_waterfall", [Operations ladder by component: our builds in the model (day-730 forecast) to our final cash.]) <fig_ops_waterfall>
  #how[
    - First bar: our builds in the model on the day-730 forecast (#R.ours_fc). Last bar: actual final cash (#R.final).
    - Actual demand #R.demand_step: the model with real daily demand instead of the forecast.
    - Production #R.ops_production and interest #R.ops_interest are the largest losses.
    - Sales cover days 731–#R.last_lost only (#R.ops_sales)\; later sales are in the residual (#R.ops_residual).
  ]
]

#floating[
  #fig("recon_cash_gap", [Cash: actual (export) vs the model with our builds on actual demand.]) <fig_cash_gap>
  #how[
    - Top: actual cash (red, export to day #R.last_cash, dot = final cash) and the model (blue).
    - Bottom: the gap, actual − model. Dotted lines: period ends.
    - The gap opens in the first period (#R.gap_end_730_854 by day 854) and is largest on day #R.gap_peak_day (#R.gap_peak).
    - It ends at #R.gap_act_total on day 1460 (days 1420–1460: final cash only).
    - Daily swings of about \$0.4–0.8M: the game charges a whole batch when it starts\; the model pays as it produces.
  ]
]

#tbl("recon_periods_cash", [Change in the cash gap (actual − model) per period, split by component (\$k).]) <tbl_periods_cash>

#tbl("recon_periods_qty", [Quantities behind @tbl_periods_cash: lost drums, drums made, and the pipeline gap (stock + trucks + WIP, actual − model) at the period end.]) <tbl_periods_qty>

#floating[
  #fig("recon_stock_lost", [Warehouse stock and cumulative lost drums: actual vs the model.]) <fig_stock_lost>
  #how[
    - Same actual demand, three lines. Red: our operations (game export). Blue: hindsight model, our builds, production and shipments chosen with demand known in advance.
    - Green: the day-730 plan (MILP on the day-730 forecast, settings tuned in the simulator, Q: #R.plan_q_best), played in the game simulator on actual demand, mean of 20 order splits. It has its own builds.
    - Top: warehouse stock. Peaks: actual #R.stock_act_peak (day #R.stock_act_peak_day), hindsight #R.stock_mod_peak (day #R.stock_mod_peak_day), day-730 plan #R.stock_plan_peak (day #R.stock_plan_peak_day).
    - Bottom: lost drums added up from day 731 to #R.last_lost: actual #R.lost_act_to, hindsight #R.lost_mod_to, day-730 plan #R.lost_plan_to.
  ]
]

#tbl("recon_lost_region", [Lost drums per region and period: actual (export) vs the model.]) <tbl_lost_region>

== Period by period
- *730–854* (#R.dgap_730_854): sales #R.sales_730_854, production #R.production_730_854.
  - Lost drums, actual vs model: Fardo #R.lost_far_730_854, Calopeia #R.lost_cal_730_854, Sorange #R.lost_sor_730_854, Entworpe #R.lost_ent_730_854, Tyran #R.lost_tyr_730_854.
- *854–1174* (#R.dgap_854_1174): sales #R.sales_854_1174, production #R.production_854_1174.
  - Fardo lost #R.lost_far_854_1174\; the other regions lost none.
- *1174–1239* (#R.dgap_1174_1239): production #R.production_1174_1239, residual #R.residual_1174_1239.
- *1239–1373* (#R.dgap_1239_1373): sales #R.sales_1239_1373, production #R.production_1239_1373, residual #R.residual_1239_1373.
  - Lost drums: Calopeia #R.lost_cal_1239_1373, Sorange #R.lost_sor_1239_1373, Tyran #R.lost_tyr_1239_1373, Entworpe #R.lost_ent_1239_1373.
- *1373–1420* (#R.dgap_1373_1420): production #R.production_1373_1420\; sales not documented (lost-demand export ends on day #R.last_lost).
- *1420–1460* (#R.dgap_1420_1460): only the final cash is documented\; all of it is residual.
- Settings changed in each period: @tbl_actions_by_period.

#tbl("recon_actions_by_period", [Settings we changed in each period (transaction history).]) <tbl_actions_by_period>

= The plan as game settings, in a simulation of the game <sec_sim>

- The MILP plans builds and daily flows on expected demand. The game runs on *settings*: build orders, an order point R and quantity Q per factory → warehouse lane, and which warehouse may serve which region.
- `analysis/game_sim.py` turns the MILP's day-730 plan into settings and simulates the game day by day\; `analysis/plan_sim.ipynb` runs it.
- Everything uses day-730 information, except the last two rungs (actual demand, real game).

== The simulator, checked against the game

#tbl("sim_validation", [Simulator check: our settings (transaction history) on the actual daily demand, against the game's exports. Simulation: mean of 20 order splits.]) <tbl_sim_validation>

#floating[
  #fig("sim_validation", [Cash, game (export) vs the simulation with our settings on actual demand.]) <fig_sim_validation>
  #how[
    - Red: the game's cash (export). Blue: the simulator with our settings on the actual daily demand.
    - The two lines run close\; from about day 920 the simulation runs a little higher.
    - Final cash: simulation #P.ours_act_sim (range #P.ours_act_lo–#P.ours_act_hi over order splits), game #P.final.
  ]
]

- Rules taken from the exports: one batch at a time at full capacity, paid when it starts, trucked when done (the batch times match the export to 0.001 day)\; capacity online 90 days after the order, warehouses 60.
- Rules assumed (not visible in the exports): orders of 3–12 drums (Entworpe 250), as in the team's `tools/endsim*.js`\; an unfilled order waits one day, then the rest is lost\; part-fills allowed\; nearest allowed warehouse first.
- The simulator ends #P.game_vs_sim away from the game (the team's own day-1421 JS model was off by a similar amount). That gap is the last rung of the ladder.

== From the MILP plan to settings

- Settings made from the plan (`settings_from_plan`):
  - builds and serving rules as in the MILP\;
  - each warehouse fed by the factory that sends it most in the MILP, re-chosen every 10 days\;
  - R every 10 days = planned inflow over the lead time + the MILP's planned stock\; where the MILP runs the factory at capacity, R is raised so the factory never waits\;
  - Q and each factory's last production day tuned in the simulator, on #P.n_train scenarios (@tbl_sim_tuning)\; every plan is scored on the same #P.n_test other scenarios.
- Day-730 scenarios: the day-730 forecast plus the day-730 noise: Calopeia σ = #(P.k_cal)·√level, Sorange σ = #P.sd_sor (constant, as the team assumed then), Tyran #P.sd_tyr, Fardo #P.sd_far, Entworpe 250-drum orders on #P.p_ent of days.

#tbl("sim_tuning", [Tuning the plan's settings: batch size Q and the last production day of each factory (Calopeia, Sorange, Fardo).]) <tbl_sim_tuning>

== The simulated ladder

#floating[
  #fig("sim_ladder", [From the MILP plan to our final cash, in one instrument: the game simulator on day-730 scenarios.]) <fig_sim_ladder>
  #how[
    - First bar: the MILP's value on expected demand (#P.milp). Last bar: the real final cash (#P.final).
    - Plan as settings, no noise #P.rung1\; day-730 noise #P.rung2: the plan's settings reach #P.plan_sim.
    - The four build changes together: #P.build_rungs\; no Tyran/Entworpe warehouses #P.rung4, Sorange 61.02 #P.rung5.
    - Our serving rules #P.rung8, then our R and Q #P.rung9: our settings reach #P.ours_sim.
    - Actual demand #P.rung10\; game vs simulator #P.rung11.
  ]
]

#tbl("sim_ladder", [Simulated ladder. Rungs 2–9: mean end cash on the same #P.n_test day-730 scenarios\; settings changes counted one per setting changed.]) <tbl_sim_ladder>

- *Plan to settings* (#P.rung1 without noise): batches, trucks, one batch at a time, and settings that follow the plan only every 10 days. Game rules and our translation are not separated here.
- *Day-730 noise* (#P.rung2): with noise, a factory at full capacity cannot make up a lost day.
- *Build changes* (#P.build_rungs together), unlike the MILP ladder (@sec_plan):
  - without the Tyran and Entworpe warehouses: #P.rung4 (the MILP said #R.step2)\;
  - Sorange 61.02 instead of 82.7: #P.rung5 (MILP: #R.step3).
- *Our settings vs the plan's, on our builds* (#P.settings_rungs):
  - serving rules first (#P.rung8), then R and Q (#P.rung9)\;
  - in the other order: R and Q #P.lanes_first, then serving #P.serve_after_lanes. The two interact (#P.interaction).
- Our #P.our_actions settings changes did #P.plan_vs_ours better than the plan's #P.plan_actions in the simulator.

#tbl("sim_cash_items", [Where the cash goes, plan settings vs our settings (mean of the #P.n_test test scenarios).]) <tbl_sim_cash_items>

- Our settings sold fewer drums (revenue #P.diff_revenue) and paid more fulfilment (#P.diff_fulfilment: Tyran and Entworpe served from other regions).
- They saved on builds (#P.diff_builds), production (#P.diff_production), trucks (#P.diff_trucks) and setups (#P.diff_setup).
- Drums left at the end: plan #P.left_plan, ours #P.left_ours.

= The team's planner (HTML), run as on day 730 <sec_planner>

- Source: `data/scg_planner_3day.v4.html`, the team's browser planner.
- `analysis/planner_run.mjs` runs the page's own script in Node, unchanged, from the page's default day-730 position (cash, Calopeia capacity 70, stock 2,528). The page ignores demand after its start day.
- Only the page's drawing is skipped. Its random seeds are fixed, so the run repeats exactly.
- *Version caveat.* The file is the planner's last version, saved at the day-796 restart, with endgame rows edited up to day 1421 (those rows only change its Schedule screen, which is not used here).
  - Its code, including the preset below, may have changed after day 730\; no earlier version is available.
  - So this section shows what *this* version recommends with day-730 data, not necessarily what the team saw on day 730.

== What the planner does

- It is a simulation search, not an optimisation, and it does not use the MILP.
- Forecast (@tbl_planner_forecast):
  - Calopeia from the same days of earlier years (±14-day average)\;
  - Sorange a straight line fitted from day #P.pl_fit_from\;
  - Tyran, Entworpe, Fardo flat\;
  - all fall to 0 from day 1430.
- Noise: Poisson orders, order sizes uniform between each region's smallest and largest order. That gives σ = k·√level with k #P.pl_k_min–#P.pl_k_max in every region but Entworpe (250-drum orders), Sorange included.
- Search:
  - #P.pl_networks networks (4 options in each new region × Calopeia capacity × new-factory size) screened on #P.pl_reps1 runs, finalists re-run on #P.pl_reps2\;
  - then, per route: shipping, batch size and safety factor z\; a rule for adding capacity in steps\; the endgame.
- Order point = expected demand over the lead time + stock for coming stretches where demand exceeds capacity + z·σ·√lead time, one value per #P.pl_review days.
- Last, it compares its search with a hand-set preset ("Sorange + Fardo local factories") and a variant with a lower Sorange order point, on 200 common demand paths, and follows the best.

== Its day-730 recommendation

#tbl("planner_plans", [The planner's three plans and our settings. Planner's own simulator: its 200 common demand paths. Game simulator (`game_sim`): 100 paths from the planner's demand model\; the #P.n_test day-730 scenarios of @sec_sim\; actual demand, 20 order splits.]) <tbl_planner_plans>

- Chosen: the preset, #P.pl_own in the planner's own simulator, #P.pl_preset_gain above its own search (#P.pl_search_own: #P.pl_search_net).
- The preset's settings (#P.pl_actions settings changes):
  - builds on day 730: Sorange factory #P.pl_sor_cap and Fardo factory #P.pl_far_cap with their warehouses\; Tyran and Entworpe served from the Calopeia warehouse\; no Calopeia capacity added\;
  - order points #P.pl_cal_r / #P.pl_sor_r / #P.pl_far_r and batches #P.pl_cal_q / #P.pl_sor_q / #P.pl_far_q (Calopeia / Sorange / Fardo)\;
  - batch cut to #P.pl_cut_q on day #P.pl_cal_cut (Calopeia) and day #P.pl_sor_cut (Sorange)\;
  - quantity 0 on day #P.pl_cal_stop (Calopeia), #P.pl_sor_stop (Sorange), #P.pl_far_stop (Fardo).
- The planner's own search did not build in Fardo. In its simulator, the best network with a Fardo factory scored #P.pl_far_fac_vs_none against not serving Fardo (@tbl_planner_options). The Fardo factory came from the preset.
- The two simulators agree: the preset in `game_sim` on the planner's demand model scores #P.pl_psc, #P.pl_agree from the planner's own score.

#tbl("planner_options", [The planner's search: the best network with each option of each region, and its gap to the region's best option (planner's own simulator, #P.pl_reps2 runs).]) <tbl_planner_options>

== Forecast: the planner vs the MILP

#tbl("planner_forecast", [Demand over days 731–1460 (drums): the planner's forecast, the MILP's day-730 forecast, actual.]) <tbl_planner_forecast>

- Sorange: planner #P.pl_sor_planner, MILP #P.pl_sor_milp (#P.pl_sor_gap), actual #P.pl_sor_actual.
- Entworpe: planner #P.pl_ent_planner, actual #P.pl_ent_actual.
- The other regions: the two forecasts are nearly the same.

== From the planner's plan to our settings

- On the day-730 scenarios: the preset #P.pl_test, our settings #P.pl_ours_test (#P.pl_ours_vs_pre_test). The MILP plan's settings: #P.plan_sim (#P.pl_milp_vs_pre against the preset).
- @tbl_planner_bridge swaps in our settings one layer at a time: builds, serving, order points and quantities.

#tbl("planner_bridge", [From the planner's chosen plan to our settings, one layer at a time, on three demand sets: the day-730 scenarios (MILP forecast), the planner's demand model, actual demand.]) <tbl_planner_bridge>

- Our builds (Calopeia +#P.our_cal_add on day #P.our_cal_add_day, and our build times):
  - #P.pl_layer1_test on the day-730 scenarios, #P.pl_layer1_act on actual demand\;
  - #P.pl_layer1_psc on the planner's own demand: there, with the preset's Calopeia order point of #P.pl_cal_r, the extra capacity is left as stock: #P.pl_layer1_left_psc drums at the end (preset: #P.pl_layer0_left_psc).
- Our serving rules: #P.pl_layer2_test on the day-730 scenarios.
- Our order points and quantities: #P.pl_layer3_test on the day-730 scenarios\; #P.pl_layer3_psc on the planner's demand, where the leftover falls to #P.pl_layer3_left_psc drums.
- Our Sorange order point of #P.our_sor_r_low (day #P.our_sor_r_day) is the value of the planner's variant with a lower Sorange order point (#P.pl_lean_sor_r).
- On actual demand: preset #P.pl_act, our settings #P.ours_act_sim (#P.pl_ours_vs_pre_act).

= Demand volatility as known at each decision day <sec_vol>

- *Team's statement* (given for this write-up, not a primary source):
  - Sorange volatility seemed to increase, and we re-estimated it as we went, as σ = k·√level\;
  - the other regions seemed to have constant volatility.
- How the numbers were computed at the time is not documented. Here they are re-computed with demand data up to each decision day only.
- Decision days: the days we changed a setting (#R.vol_days).
- Fits, the same as `demand.ipynb`:
  - Sorange: linear trend from day 640\; k from the residuals\; σ = k·√(trend level on that day)\;
  - check without the √level assumption: standard deviation of the last 90 days' residuals\;
  - Calopeia: residuals around the sinusoid\; Tyran, Fardo: daily demand from day 670.

#floating[
  #fig("recon_volatility", [Demand volatility σ (drums/day) with data up to each decision day.]) <fig_volatility>
  #how[
    - Each dot uses only the demand known on that decision day.
    - Red: Sorange σ = k·√level rose from #R.sor_sigma_first (day #R.vol_first) to #R.sor_sigma_last (day #R.vol_last).
    - Dashed red: the last 90 days' spread rose from #R.sor_r90_first to #R.sor_r90_last.
    - Blue, green, purple: Calopeia #R.cal_sigma_range, Tyran #R.tyr_sigma_range, Fardo #R.far_sigma_range.
  ]
]

#tbl("recon_volatility", [Volatility with data up to each decision day. σ in drums/day\; Entworpe: daily spike probability.]) <tbl_volatility>

- The data agree with the statement:
  - Sorange σ rose with its level (#R.sor_level_first → #R.sor_level_last drums/day), on both measures\;
  - Calopeia, Tyran and Fardo stayed between #R.oth_sigma_min and #R.oth_sigma_max.
- k itself fell from #R.sor_k_first to #R.sor_k_last: the rise in σ came from the rising level, not from a larger k.
- Entworpe's spike probability moved between #R.ent_p_min and #R.ent_p_max\; the early values rest on few spikes.
- The MILP plans on expected demand, without σ.
- Team's statement: the order points came from expected costs that include the variance (no simulation)\; that worksheet is not documented (@sec_gaps).
- The planner file (@sec_planner) sets order points with a formula and a safety factor tuned in its own simulation\; its chosen preset fixes them at #P.pl_cal_r / #P.pl_sor_r / #P.pl_far_r.

= Gaps: what the primary sources do not show <sec_gaps>

- *Why* each build differs from the MILP plan. Only the autopsy gives reasons, and it is not a primary source. Would close it: notes written at the time.
- The MILP re-runs during the game: no record of their dates, inputs or outputs.
- The (R, Q) expected-cost calculations: no worksheet\; only the resulting settings are documented.
- The volatility estimates used at the time: only the team's statement (@sec_vol)\; the values here are re-computed.
- Earlier versions of the HTML planner (v3 and before): not available. The v4 file is the last version, so its day-730 recommendation (@sec_planner) may differ from what the team saw on day 730.
- The plan-to-settings translation (@sec_sim) is ours: the team's own translation is not documented. Game rules not visible in the exports (order sizes, part-fills, how a factory with several lanes picks the next batch) are assumptions.
- The order in which the day-730 decisions were weighed. The transaction history gives the times (730.15–730.47), not the reasoning\; the ladder order is our choice.
- Lost demand after day #R.last_lost, stock after day #R.last_stock, production after day #R.last_prod.
- Days 1420–1460: only the final cash (#R.final_full)\; #R.residual_1420_1460 of the gap is unexplained.
- Which warehouse served which region after day 854 (the shipments export ends there): fulfilment cost differences are in the residual.
