// Our game actions next to the MILP model plan's recommended actions.
// Tables and numbers come from location_model.ipynb (last cell); rerun it, then
// `uv run build.py`.

#set page(paper: "a4", margin: (x: 1.5cm, y: 1.8cm), numbering: "1")
#set text(font: ("Helvetica", "Arial", "Liberation Sans", "DejaVu Sans"), size: 10pt)
#set table(stroke: 0.5pt + gray, inset: (x: 5pt, y: 3.5pt))
#show table.cell.where(y: 0): strong
#show table: set text(size: 8pt)
#show figure: set block(breakable: true)
#show figure.where(kind: table): set figure.caption(position: top)
#show raw: set text(size: 8.5pt)

#let A = json("../assets/data/actions_compare.json")
#let green = rgb("#d6f0d6")
#let red = rgb("#f6d4d4")
#let swatch(c) = box(fill: c, stroke: 0.5pt + gray, width: 0.9em, height: 0.9em, baseline: 0.1em)

#align(center)[
  #text(size: 16pt, weight: "semibold")[Our actions vs the model plan's] \
  Supply Chain Game, team leanmachine · days 730–1460
]

- Ours: #A.n_ours setting changes in the game's transaction history.
- Model: the day-730 MILP plan, simplified to 2 capacity steps and written as #A.n_model game settings.
  - Builds, shipping and serving rules come from the MILP.
  - Order points, quantities and stop days come from the same plan turned into game settings and tuned in the game simulator on day-730 scenarios (`analysis/plan_sim.ipynb`\; see `reconstruction.pdf`, section 5).
  - The simulated settings update each order point every 10 days\; the table shows the first value and, in the model's source column of `summary.pdf`, how many updates follow. They also use extra lanes early in the game, shown as their own rows.
- #swatch(green) green: same setting with the same value (#A.n_same pairs).
- #swatch(red) red: no match (#A.n_diff pairs with different values, #A.n_ours_only ours only, #A.n_model_only model only).

= Matching rules (assumptions)

- Same setting under two names counts as one: "Build factory in X (total capacity)", "Schedule factory capacity change in X (new total)" and "Schedule factory capacity change in X".
- Only the factory priority levels are still TBD (the game rule is unconfirmed)\; a TBD value would match any value we set, except our mistakes (#A.n_tbd_matched of #A.n_model_tbd matched).
- Order points and quantities match only when the values are equal: the simulated values rarely equal ours, so most show red.
- Timing is ignored for matching; each cell shows its own day.
- A pair is shown side by side even when the values differ (red).
- Our #A.n_mistakes mistakes (swapped point and quantity, a mis-click) never match.
- Rows are in day order: our day where we acted, else the model's day.

#figure(
  include "../assets/tables/actions_compare_counts.typ",
  kind: table,
  caption: [Rows of the table below, by type and match.],
)

#figure(
  include "../assets/tables/actions_side_by_side.typ",
  kind: table,
  caption: [Our actions (left) and the model plan's (right). Green = same setting and value; red = no match.],
) <tbl_side_by_side>
