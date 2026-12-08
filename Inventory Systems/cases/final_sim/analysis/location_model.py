"""Day-730 facility location and capacity model for the supply chain game.

A daily mixed-integer program over days 731-1460 that maximises cash on day 1460:

* where and when to build factories and warehouses, and how much factory capacity
  to buy (build decisions on a 10-day grid);
* daily production and truck shipments factory -> warehouse (7 or 14 days in transit);
* daily sales warehouse -> customer region, up to the expected demand.

Simplifications (deliberate, see the notebook):

* demand is the *expected* daily demand (no noise, Entworpe smoothed to 250*p/day);
* production is continuous; the $1,500 batch setup is spread as $1,500/400 per drum;
* inbound shipments are full trucks (truck $/200 per drum); mail is not used;
* any warehouse may serve any region (the "serve region?" ticks); the model does not
  enforce the game's "nearest" rule;
* an order that cannot be filled is lost at once (the game waits 1 day).
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field

import gurobipy as gp
import numpy as np
import polars as pl
from gurobipy import GRB
from scipy.optimize import curve_fit

REGIONS = ["Calopeia", "Sorange", "Tyran", "Entworpe", "Fardo"]
ISLAND = "Fardo"

START_DAY = 730
END_DAY = 1460
DAYS = np.arange(START_DAY + 1, END_DAY + 1)  # 731..1460

PRICE = 1_450
PRODUCTION = 1_000
BATCH_SETUP = 1_500
BATCH_SIZE = 400  # used only to spread the setup cost per drum
FACTORY_BUILD = 500_000
CAPACITY_COST = 50_000  # per drum/day
WAREHOUSE_BUILD = 100_000
FACTORY_LEAD = 90
WAREHOUSE_LEAD = 60
HOLD_PER_DAY = 100 / 365
DAILY_GROWTH = 1 + 0.10 / 365
WIND_DOWN = 1430
BUILD_GRID = 10  # build / capacity decisions every 10 days
BIG_CAP = 400  # big-M: most drums/day added in one step (capacity needs a factory)
BIG_FLOW = 2_000  # big-M: most drums arriving at a warehouse in one day (warehouse must be open)

START_CASH = 6_797_000
START_CAPACITY = {"Calopeia": 70.0}
START_WAREHOUSES = {"Calopeia"}
START_STOCK = {"Calopeia": 2_528}


def relation(a: str, b: str) -> str:
    if a == b:
        return "same"
    if ISLAND in (a, b):
        return "island"
    return "continent"


TRUCK_COST = {"same": 15_000, "continent": 20_000, "island": 45_000}
TRUCK_DAYS = {"same": 7, "continent": 7, "island": 14}
FULFILLMENT = {"same": 150, "continent": 200, "island": 400}


def lane_cost(i: str, w: str) -> float:
    """Variable cost per drum made in factory i and trucked to warehouse w (excl. fulfillment)."""
    rel = relation(i, w)
    return (PRODUCTION + BATCH_SETUP / BATCH_SIZE + TRUCK_COST[rel] / 200
            + HOLD_PER_DAY * TRUCK_DAYS[rel])


# --------------------------------------------------------------------------- demand

def _sinusoid(t, level, amp, phase):
    return level + amp * np.sin(2 * np.pi * t / 365 + phase)


def wind_down(days: np.ndarray, t0: float = WIND_DOWN, t1: float = END_DAY) -> np.ndarray:
    """Linear fall from 1 at t0 to 0 at t1 (we were told demand falls in the last 30 days)."""
    return np.clip((t1 - days) / (t1 - t0), 0, 1)


def expected_demand(df: pl.DataFrame, fit_from: int, fit_to: int,
                    ramp=(WIND_DOWN, END_DAY)) -> dict[str, np.ndarray]:
    """Expected daily demand on DAYS, fitted on fit_from < day <= fit_to.

    Same models as demand.ipynb: Calopeia sinusoid (365-day period), Sorange linear trend
    from launch (day 640), Tyran / Fardo constant level (skipping the launch month),
    Entworpe 250 x daily spike probability. All multiplied by the end-of-game ramp.
    """
    fit = df.filter((pl.col("day") > fit_from) & (pl.col("day") <= fit_to))
    t = fit["day"].to_numpy().astype(float)
    out = {}
    p, _ = curve_fit(_sinusoid, t, fit["Calopeia"].to_numpy().astype(float), p0=[40, 30, -1.5])
    out["Calopeia"] = np.clip(_sinusoid(DAYS, *p), 0, None)
    sor = fit.filter(pl.col("day") >= 640)
    b = np.polyfit(sor["day"].to_numpy(), sor["Sorange"].to_numpy(), 1)
    out["Sorange"] = np.clip(np.polyval(b, DAYS), 0, None)
    for r in ["Tyran", "Fardo"]:
        out[r] = np.full(len(DAYS), fit.filter(pl.col("day") >= 670)[r].mean())
    ent = fit.filter(pl.col("day") >= 645)["Entworpe"]
    out["Entworpe"] = np.full(len(DAYS), 250 * float((ent > 0).mean()))
    m = wind_down(DAYS, *ramp)
    return {r: out[r] * m for r in REGIONS}


# --------------------------------------------------------------------------- model

@dataclass
class Network:
    """A fixed build plan: {region: [(day, drums/day added), ...]} and {region: build day}."""
    capacity: dict[str, list[tuple[int, float]]] = field(default_factory=dict)
    warehouses: dict[str, int] = field(default_factory=dict)


@dataclass
class Result:
    name: str
    end_cash: float
    builds: pl.DataFrame
    daily: pl.DataFrame  # day, region, demand, sold, lost
    lanes: pl.DataFrame  # factory, warehouse, drums
    serving: pl.DataFrame  # warehouse, customer, drums
    cash: np.ndarray
    capacity: pl.DataFrame  # day, factory, capacity
    stock: pl.DataFrame  # day, warehouse, stock
    gap: float
    production: pl.DataFrame  # day, factory, drums
    ships: pl.DataFrame | None = None  # day, factory, warehouse, drums (daily lane flows; newer solves only)


def solve(demand: dict[str, np.ndarray], fixed: Network | None = None, name: str = "",
          time_limit: float = 300, mip_gap: float = 1e-3, verbose: bool = False,
          commit_before: int | None = None) -> Result:
    """Maximise cash on day 1460. If `fixed` is given, the build plan is fixed to it
    (operations are still optimised). With `commit_before`, only build decisions on days
    before it are fixed to `fixed`; decisions from that day on are free (re-planning)."""
    m = gp.Model(name or "scg")
    m.Params.OutputFlag = int(verbose)
    m.Params.TimeLimit = time_limit
    m.Params.MIPGap = mip_gap

    T = list(DAYS)
    grid = list(range(START_DAY, END_DAY + 1, BUILD_GRID))
    D = {(c, t): demand[c][k] for c in REGIONS for k, t in enumerate(T)}
    L = {(i, w): TRUCK_DAYS[relation(i, w)] for i in REGIONS for w in REGIONS}

    # --- build decisions
    f_grid = [g for g in grid if g + FACTORY_LEAD <= END_DAY]
    w_grid = [g for g in grid if g + WAREHOUSE_LEAD <= END_DAY]
    new_f = [i for i in REGIONS if i not in START_CAPACITY]
    new_w = [w for w in REGIONS if w not in START_WAREHOUSES]
    yF = m.addVars(new_f, f_grid, vtype=GRB.BINARY, name="buildF")
    yW = m.addVars(new_w, w_grid, vtype=GRB.BINARY, name="buildW")
    add = m.addVars(REGIONS, f_grid, lb=0, name="addCap")
    m.addConstrs((yF.sum(i, "*") <= 1 for i in new_f), name="oneF")
    m.addConstrs((yW.sum(w, "*") <= 1 for w in new_w), name="oneW")
    m.addConstrs((add[i, g] <= BIG_CAP * gp.quicksum(yF[i, h] for h in f_grid if h <= g)
                  for i in new_f for g in f_grid), name="capNeedsFactory")

    if fixed is not None:
        cap_plan = {(i, g): 0.0 for i in REGIONS for g in f_grid}
        for i, adds in fixed.capacity.items():
            for day, k in adds:
                g = max(h for h in f_grid if h <= day)
                cap_plan[i, g] += k
        def frozen(g):
            return commit_before is None or g < commit_before

        for (i, g), k in cap_plan.items():
            if frozen(g):
                add[i, g].lb = add[i, g].ub = k
        for i in new_f:
            first = min((day for day, k in fixed.capacity.get(i, []) if k > 0), default=None)
            for g in f_grid:
                if frozen(g):
                    v = 1.0 if first is not None and g == max(h for h in f_grid if h <= first) else 0.0
                    yF[i, g].lb = yF[i, g].ub = v
        for w in new_w:
            day = fixed.warehouses.get(w)
            for g in w_grid:
                if frozen(g):
                    v = 1.0 if day is not None and g == max(h for h in w_grid if h <= day) else 0.0
                    yW[w, g].lb = yW[w, g].ub = v

    # --- operations
    lanes = [(i, w, t) for i in REGIONS for w in REGIONS for t in T if t + L[i, w] <= END_DAY]
    f = m.addVars(lanes, lb=0, name="ship")
    s = m.addVars(REGIONS, REGIONS, T, lb=0, name="sell")  # warehouse, customer, day
    I = m.addVars(REGIONS, T, lb=0, name="stock")
    C = m.addVars([START_DAY] + T, lb=0, name="cash")

    def capacity(i, t):
        return START_CAPACITY.get(i, 0.0) + gp.quicksum(add[i, g] for g in f_grid if g + FACTORY_LEAD <= t)

    def wh_open(w, t):
        if w in START_WAREHOUSES:
            return 1
        return gp.quicksum(yW[w, g] for g in w_grid if g + WAREHOUSE_LEAD <= t)

    m.addConstrs((gp.quicksum(f[i, w, t] for w in REGIONS if (i, w, t) in f) <= capacity(i, t)
                  for i in REGIONS for t in T), name="cap")
    arrivals = {(w, t): gp.quicksum(f[i, w, t - L[i, w]] for i in REGIONS if (i, w, t - L[i, w]) in f)
                for w in REGIONS for t in T}
    m.addConstrs((arrivals[w, t] <= BIG_FLOW * wh_open(w, t)
                  for w in new_w for t in T), name="whOpen")
    for w in REGIONS:
        for k, t in enumerate(T):
            prev = START_STOCK.get(w, 0) if k == 0 else I[w, T[k - 1]]
            m.addConstr(I[w, t] == prev + arrivals[w, t] - s.sum(w, "*", t), name=f"bal[{w},{t}]")
    m.addConstrs((s.sum("*", c, t) <= D[c, t] for c in REGIONS for t in T), name="demand")

    # --- cash
    def build_cost(t):
        if t not in grid:
            return 0
        e = 0
        if t in f_grid:
            e += FACTORY_BUILD * gp.quicksum(yF[i, t] for i in new_f)
            e += CAPACITY_COST * gp.quicksum(add[i, t] for i in REGIONS)
        if t in w_grid:
            e += WAREHOUSE_BUILD * gp.quicksum(yW[w, t] for w in new_w)
        return e

    m.addConstr(C[START_DAY] == START_CASH - build_cost(START_DAY), name="cash0")
    for t in T:
        revenue = PRICE * gp.quicksum(s[w, c, t] for w in REGIONS for c in REGIONS)
        fulfil = gp.quicksum(FULFILLMENT[relation(w, c)] * s[w, c, t] for w in REGIONS for c in REGIONS)
        make = gp.quicksum(lane_cost(i, w) * f[i, w, t] for i in REGIONS for w in REGIONS if (i, w, t) in f)
        hold = HOLD_PER_DAY * I.sum("*", t)
        m.addConstr(C[t] == DAILY_GROWTH * C[t - 1] + revenue - fulfil - make - hold - build_cost(t),
                    name=f"cash[{t}]")

    m.setObjective(C[END_DAY], GRB.MAXIMIZE)
    m.optimize()
    if m.SolCount == 0:
        raise RuntimeError(f"{name}: no solution (status {m.Status})")

    # --- results
    rows = []
    for i in REGIONS:
        for g in f_grid:
            k = add[i, g].X
            built = i in new_f and yF[i, g].X > 0.5
            if k > 1e-6 or built:
                rows.append({"day": g, "region": i, "what": "factory" if built else "capacity",
                             "drums/day": round(k, 2), "online": g + FACTORY_LEAD,
                             "cost $": (FACTORY_BUILD if built else 0) + CAPACITY_COST * k})
    for w in new_w:
        for g in w_grid:
            if yW[w, g].X > 0.5:
                rows.append({"day": g, "region": w, "what": "warehouse", "drums/day": None,
                             "online": g + WAREHOUSE_LEAD, "cost $": WAREHOUSE_BUILD})
    builds = pl.DataFrame(rows, schema={"day": pl.Int64, "region": pl.String, "what": pl.String,
                                        "drums/day": pl.Float64, "online": pl.Int64, "cost $": pl.Float64})
    builds = builds.sort("day", "region")

    daily = pl.DataFrame([
        {"day": t, "region": c, "demand": D[c, t], "sold": sum(s[w, c, t].X for w in REGIONS)}
        for c in REGIONS for t in T
    ]).with_columns((pl.col("demand") - pl.col("sold")).alias("lost"))
    lane_tbl = pl.DataFrame([
        {"factory": i, "warehouse": w, "drums": sum(f[i, w, t].X for t in T if (i, w, t) in f)}
        for i in REGIONS for w in REGIONS
    ]).filter(pl.col("drums") > 0.5)
    serving = pl.DataFrame([
        {"warehouse": w, "customer": c, "drums": sum(s[w, c, t].X for t in T)}
        for w in REGIONS for c in REGIONS
    ]).filter(pl.col("drums") > 0.5)
    cap_tbl = pl.DataFrame([
        {"day": t, "factory": i, "capacity": START_CAPACITY.get(i, 0.0)
         + sum(add[i, g].X for g in f_grid if g + FACTORY_LEAD <= t)}
        for i in REGIONS for t in T
    ])
    stock = pl.DataFrame([{"day": t, "warehouse": w, "stock": I[w, t].X} for w in REGIONS for t in T])
    cash = np.array([C[t].X for t in [START_DAY] + T])
    production = pl.DataFrame([
        {"day": t, "factory": i, "drums": sum(f[i, w, t].X for w in REGIONS if (i, w, t) in f)}
        for i in REGIONS for t in T
    ])
    ships = pl.DataFrame([{"day": t, "factory": i, "warehouse": w, "drums": f[i, w, t].X}
                          for (i, w, t) in lanes if f[i, w, t].X > 1e-6],
                         schema={"day": pl.Int64, "factory": pl.String, "warehouse": pl.String, "drums": pl.Float64})
    return Result(name, C[END_DAY].X, builds, daily, lane_tbl, serving, cash, cap_tbl, stock,
                  m.MIPGap, production, ships)


def network_from(result: Result) -> Network:
    """The build plan of a solved model, to re-run it on other demand."""
    net = Network()
    for row in result.builds.iter_rows(named=True):
        if row["what"] == "warehouse":
            net.warehouses[row["region"]] = row["day"]
        elif row["drums/day"]:
            net.capacity.setdefault(row["region"], []).append((row["day"], row["drums/day"]))
    return net


def action_list(result: Result) -> pl.DataFrame:
    """Builds in date order, merged into one readable line per day and region."""
    return (
        result.builds
        .with_columns(
            pl.when(pl.col("what") == "warehouse").then(pl.lit("build warehouse"))
            .when(pl.col("what") == "factory").then(pl.format("build factory, {} drums/day", pl.col("drums/day").round(1)))
            .otherwise(pl.format("add {} drums/day of capacity", pl.col("drums/day").round(1)))
            .alias("action")
        )
        .select("day", "region", "action", "online", pl.col("cost $").round(0))
    )


# --------------------------------------------------------------------------- re-planning

LAST_USEFUL_BUILD = END_DAY - FACTORY_LEAD  # 1370: later factory capacity cannot be ready in time


def demand_known_at(df: pl.DataFrame, t: int) -> dict[str, np.ndarray]:
    """What a planner on day t would use: actual demand for days <= t, and for days > t
    the forecast fitted on data up to day t (times the known end-of-game ramp)."""
    fc = expected_demand(df, 0, t)
    actual = df.filter(pl.col("day").is_in(DAYS.tolist())).sort("day")
    past = DAYS <= t
    return {r: np.where(past, actual[r].to_numpy().astype(float), fc[r]) for r in REGIONS}


@dataclass
class RollingResult:
    every: int
    network: Network  # all builds committed over the game
    log: pl.DataFrame  # one row per committed build: re-plan day, build day, region, what, drums/day
    replans: list[int]


def rolling_plan(df: pl.DataFrame, every: int, last: int = LAST_USEFUL_BUILD,
                 time_limit: float = 120, mip_gap: float = 2e-3, first: Result | None = None) -> RollingResult:
    """Re-plan every `every` days from day 730 to `last`.

    On each re-plan day t: refit the forecast on data up to t, solve with all builds before t
    fixed, and commit the builds dated t .. t+every-1 (on the last re-plan, all later builds).
    `first` can pass in an already-solved day-730 plan (the same model as the first re-plan).
    """
    committed = Network()
    rows = []
    replans = list(range(START_DAY, last + 1, every))
    for k, t in enumerate(replans):
        if k == 0 and first is not None:
            res = first
        else:
            res = solve(demand_known_at(df, t), fixed=committed, commit_before=t,
                        name=f"replan {every} @{t}", time_limit=time_limit, mip_gap=mip_gap)
        until = replans[k + 1] if k + 1 < len(replans) else END_DAY + 1
        for row in res.builds.filter((pl.col("day") >= t) & (pl.col("day") < until)).iter_rows(named=True):
            if row["what"] == "warehouse":
                committed.warehouses[row["region"]] = row["day"]
            elif row["drums/day"]:
                committed.capacity.setdefault(row["region"], []).append((row["day"], row["drums/day"]))
            rows.append({"replan day": t, "build day": row["day"], "region": row["region"],
                         "what": row["what"], "drums/day": row["drums/day"], "cost $": row["cost $"]})
    log = pl.DataFrame(rows, schema={"replan day": pl.Int64, "build day": pl.Int64, "region": pl.String,
                                     "what": pl.String, "drums/day": pl.Float64, "cost $": pl.Float64})
    return RollingResult(every, committed, log, replans)


# --------------------------------------------------------------------------- our game history

# Every setting change in the game's transaction history (primary source): day, setting, new value
OUR_HISTORY = [
    (730.15, "Schedule factory capacity change in Sorange", "61.02"),
    (730.17, "Shipping from Calopeia factory to Calopeia warehouse", "truck"),
    (730.17, "Order quantity: Calopeia factory to Calopeia warehouse", "7,000"),
    (730.18, "Schedule factory capacity change in Fardo", "15.00"),
    (730.18, "Order point: Calopeia factory to Calopeia warehouse", "400"),
    (730.29, "Schedule warehouse in Fardo", "-"),
    (730.47, "Schedule warehouse in Sorange", "-"),
    (731.69, "Order quantity: Calopeia factory to Calopeia warehouse", "400"),
    (731.69, "Order point: Calopeia factory to Calopeia warehouse", "7,000"),
    (731.69, "Satisfy demand in Sorange from Calopeia warehouse", "allow"),
    (731.70, "Satisfy demand in Tyran from Calopeia warehouse", "allow"),
    (731.70, "Satisfy demand in Entworpe from Calopeia warehouse", "allow"),
    (734.68, "Change fulfillment policy", "nearest"),
    (770.92, "Schedule factory capacity change in Calopeia", "84.05"),
    (773.47, "Satisfy demand in Fardo from Fardo warehouse", "block"),
    (773.87, "Satisfy demand in Calopeia from Fardo warehouse", "block"),
    (773.87, "Satisfy demand in Sorange from Fardo warehouse", "block"),
    (773.87, "Satisfy demand in Tyran from Fardo warehouse", "block"),
    (773.88, "Satisfy demand in Entworpe from Fardo warehouse", "block"),
    (773.88, "Satisfy demand in Fardo from Fardo warehouse", "allow"),
    (773.96, "Satisfy demand in Fardo from Sorange warehouse", "block"),
    (791.12, "Shipping from Sorange factory to Sorange warehouse", "truck"),
    (791.12, "Order quantity: Sorange factory to Sorange warehouse", "400"),
    (791.12, "Order point: Sorange factory to Sorange warehouse", "7,000"),
    (791.24, "Shipping from Fardo factory to Fardo warehouse", "truck"),
    (791.25, "Order quantity: Fardo factory to Fardo warehouse", "200"),
    (791.25, "Order point: Fardo factory to Fardo warehouse", "650"),
    (804.05, "Order point: Sorange factory to Sorange warehouse", "1,500"),
    (993.36, "Satisfy demand in Calopeia from Sorange warehouse", "block"),
    (993.36, "Satisfy demand in Tyran from Sorange warehouse", "block"),
    (993.36, "Satisfy demand in Entworpe from Sorange warehouse", "block"),
    (1111.59, "Order point: Calopeia factory to Calopeia warehouse", "12,000"),
    (1420.25, "Order quantity: Fardo factory to Fardo warehouse", "0"),
    (1422.06, "Order quantity: Calopeia factory to Calopeia warehouse", "200"),
    (1422.46, "Satisfy demand in Calopeia from Fardo warehouse", "allow"),
    (1422.46, "Satisfy demand in Sorange from Fardo warehouse", "allow"),
    (1422.47, "Satisfy demand in Tyran from Fardo warehouse", "allow"),
    (1422.47, "Satisfy demand in Entworpe from Fardo warehouse", "allow"),
    (1425.19, "Order quantity: Calopeia factory to Calopeia warehouse", "0"),
    (1430.09, "Order quantity: Sorange factory to Sorange warehouse", "0"),
]
NOTES = {
    (730.17, "Order quantity: Calopeia factory to Calopeia warehouse"): "mistake: point and quantity swapped",
    (730.18, "Order point: Calopeia factory to Calopeia warehouse"): "mistake: point and quantity swapped",
    (731.69, "Order quantity: Calopeia factory to Calopeia warehouse"): "fix of the swap",
    (731.69, "Order point: Calopeia factory to Calopeia warehouse"): "fix of the swap",
    (773.47, "Satisfy demand in Fardo from Fardo warehouse"): "mis-click, undone at 773.88",
    (773.88, "Satisfy demand in Fardo from Fardo warehouse"): "undo of the mis-click",
    (1420.25, "Order quantity: Fardo factory to Fardo warehouse"): "0.07 days late: one more 200 batch started at 1420.18",
}


# --------------------------------------------------------------------------- reference plans

OUR_PLAN = Network(  # leanmachine, from the transaction history
    capacity={"Sorange": [(730, 61.02)], "Fardo": [(730, 15.0)], "Calopeia": [(770, 14.05)]},
    warehouses={"Sorange": 730, "Fardo": 730},
)
NINJAS_MIX = Network(  # ninjas2026: Calopeia 70 (no addition), Sorange 84; Fardo assumed as ours
    capacity={"Sorange": [(730, 84.0)], "Fardo": [(730, 15.0)]},
    warehouses={"Sorange": 730, "Fardo": 730},
)
DO_NOTHING = Network()


# --------------------------------------------------------------------------- re-planning from a state

@dataclass
class State:
    """Where the game stands at the end of day `day` (from the simulator): what a re-plan starts from."""
    day: int
    cash: float
    stock: dict[str, float]  # on hand per warehouse
    arrivals: dict[tuple[str, int], float]  # (warehouse, day) -> drums already made or on trucks
    capacity: dict[str, list[tuple[int, float]]]  # factory -> [(first day online, drums/day)], start capacity included
    factories: set[str]  # regions with a factory (built or ordered)
    warehouses: dict[str, int]  # warehouse -> first day open (open or ordered)
    ordered: dict[str, float] = field(default_factory=dict)  # warehouse -> day ordered (for settings)


def solve_from(state: State, demand: dict[str, np.ndarray], name: str = "", time_limit: float = 120,
               mip_gap: float = 2e-3, verbose: bool = False, threads: int = 0, early: bool = True) -> Result:
    """The MILP of `solve`, started from `state` on day state.day instead of the game's day-730 state:
    stock, goods in the pipeline, capacity and warehouses as they are (built or ordered), cash as it is.
    Only days after state.day are planned; new builds on grid days from state.day on.
    Tie-break (early): among plans within the solver's own tolerance (mip_gap) of the best end cash, produce as
    early as possible. Without it the MILP, which knows demand exactly, delays production right after the re-plan
    day whenever capacity it will not need later (the wind-down) lets it catch up, saving holding cost
    and interest; in the game that idle time is capacity lost for good.
    `demand` is over DAYS (only days after state.day are used)."""
    t0 = state.day
    m = gp.Model(name or "scg_from")
    m.Params.OutputFlag = int(verbose)
    m.Params.Threads = threads
    m.Params.TimeLimit = time_limit
    m.Params.MIPGap = mip_gap

    T = [int(t) for t in DAYS if t > t0]
    grid = [g for g in range(START_DAY, END_DAY + 1, BUILD_GRID) if g >= t0]
    D = {(c, t): demand[c][t - DAYS[0]] for c in REGIONS for t in T}
    L = {(i, w): TRUCK_DAYS[relation(i, w)] for i in REGIONS for w in REGIONS}

    f_grid = [g for g in grid if g + FACTORY_LEAD <= END_DAY]
    w_grid = [g for g in grid if g + WAREHOUSE_LEAD <= END_DAY]
    new_f = [i for i in REGIONS if i not in state.factories]
    new_w = [w for w in REGIONS if w not in state.warehouses]
    yF = m.addVars(new_f, f_grid, vtype=GRB.BINARY, name="buildF")
    yW = m.addVars(new_w, w_grid, vtype=GRB.BINARY, name="buildW")
    add = m.addVars(REGIONS, f_grid, lb=0, name="addCap")
    m.addConstrs((yF.sum(i, "*") <= 1 for i in new_f), name="oneF")
    m.addConstrs((yW.sum(w, "*") <= 1 for w in new_w), name="oneW")
    m.addConstrs((add[i, g] <= BIG_CAP * gp.quicksum(yF[i, h] for h in f_grid if h <= g)
                  for i in new_f for g in f_grid), name="capNeedsFactory")

    lanes = [(i, w, t) for i in REGIONS for w in REGIONS for t in T if t + L[i, w] <= END_DAY]
    f = m.addVars(lanes, lb=0, name="ship")
    s = m.addVars(REGIONS, REGIONS, T, lb=0, name="sell")
    I = m.addVars(REGIONS, T, lb=0, name="stock")
    C = m.addVars([t0] + T, lb=min(0.0, state.cash), name="cash")  # the simulator's cash may already be below 0

    def known_cap(i, t):
        return sum(k for on, k in state.capacity.get(i, []) if on <= t)

    def capacity(i, t):
        return known_cap(i, t) + gp.quicksum(add[i, g] for g in f_grid if g + FACTORY_LEAD <= t)

    def wh_open(w, t):
        if w in state.warehouses:
            return 1 if state.warehouses[w] <= t else 0
        return gp.quicksum(yW[w, g] for g in w_grid if g + WAREHOUSE_LEAD <= t)

    m.addConstrs((gp.quicksum(f[i, w, t] for w in REGIONS if (i, w, t) in f) <= capacity(i, t)
                  for i in REGIONS for t in T), name="cap")
    arrivals = {(w, t): gp.quicksum(f[i, w, t - L[i, w]] for i in REGIONS if (i, w, t - L[i, w]) in f)
                for w in REGIONS for t in T}
    m.addConstrs((arrivals[w, t] <= BIG_FLOW * wh_open(w, t) for w in REGIONS for t in T
                  if not (w in state.warehouses and state.warehouses[w] <= t)), name="whOpen")
    for w in REGIONS:
        for k, t in enumerate(T):
            prev = state.stock.get(w, 0.0) if k == 0 else I[w, T[k - 1]]
            m.addConstr(I[w, t] == prev + arrivals[w, t] + state.arrivals.get((w, t), 0.0) - s.sum(w, "*", t),
                        name=f"bal[{w},{t}]")
    m.addConstrs((s.sum("*", c, t) <= D[c, t] for c in REGIONS for t in T), name="demand")

    def build_cost(t):
        e = 0
        if t in f_grid:
            e += FACTORY_BUILD * gp.quicksum(yF[i, t] for i in new_f)
            e += CAPACITY_COST * gp.quicksum(add[i, t] for i in REGIONS)
        if t in w_grid:
            e += WAREHOUSE_BUILD * gp.quicksum(yW[w, t] for w in new_w)
        return e

    m.addConstr(C[t0] == state.cash - build_cost(t0), name="cash0")
    for t in T:
        revenue = PRICE * gp.quicksum(s[w, c, t] for w in REGIONS for c in REGIONS)
        fulfil = gp.quicksum(FULFILLMENT[relation(w, c)] * s[w, c, t] for w in REGIONS for c in REGIONS)
        make = gp.quicksum(lane_cost(i, w) * f[i, w, t] for i in REGIONS for w in REGIONS if (i, w, t) in f)
        hold = HOLD_PER_DAY * I.sum("*", t)
        m.addConstr(C[t] == DAILY_GROWTH * C[t - 1] + revenue - fulfil - make - hold - build_cost(t),
                    name=f"cash[{t}]")

    m.ModelSense = GRB.MAXIMIZE
    if not early:
        m.setObjective(C[END_DAY])
    else:
        m.setObjectiveN(C[END_DAY], index=0, priority=2, abstol=0.0, reltol=mip_gap, name="cash")
        m.setObjectiveN(gp.quicksum((END_DAY - t) * f[i, w, t] for (i, w, t) in lanes), index=1, priority=1,
                        name="early")
    m.optimize()
    if m.SolCount == 0:
        raise RuntimeError(f"{name}: no solution (status {m.Status})")
    try:  # not reported for an LP, nor for a hierarchical multi-objective solve
        gap = m.MIPGap
    except gp.GurobiError:
        gap = float("nan")
    except AttributeError:
        gap = float("nan")

    rows = []
    for i in REGIONS:
        for g in f_grid:
            k = add[i, g].X
            built = i in new_f and yF[i, g].X > 0.5
            if k > 1e-6 or built:
                rows.append({"day": g, "region": i, "what": "factory" if built else "capacity",
                             "drums/day": round(k, 2), "online": g + FACTORY_LEAD,
                             "cost $": (FACTORY_BUILD if built else 0) + CAPACITY_COST * k})
    for w in new_w:
        for g in w_grid:
            if yW[w, g].X > 0.5:
                rows.append({"day": g, "region": w, "what": "warehouse", "drums/day": None,
                             "online": g + WAREHOUSE_LEAD, "cost $": WAREHOUSE_BUILD})
    for w, d in state.ordered.items():  # warehouses already ordered: listed (cost 0) so settings keep their lanes
        rows.append({"day": int(math.floor(d)), "region": w, "what": "warehouse", "drums/day": None,
                     "online": state.warehouses[w], "cost $": 0.0})
    builds = pl.DataFrame(rows, schema={"day": pl.Int64, "region": pl.String, "what": pl.String,
                                        "drums/day": pl.Float64, "online": pl.Int64, "cost $": pl.Float64})
    builds = builds.sort("day", "region")
    daily = pl.DataFrame([
        {"day": t, "region": c, "demand": D[c, t], "sold": sum(s[w, c, t].X for w in REGIONS)}
        for c in REGIONS for t in T
    ]).with_columns((pl.col("demand") - pl.col("sold")).alias("lost"))
    lane_tbl = pl.DataFrame([
        {"factory": i, "warehouse": w, "drums": sum(f[i, w, t].X for t in T if (i, w, t) in f)}
        for i in REGIONS for w in REGIONS
    ], schema={"factory": pl.String, "warehouse": pl.String, "drums": pl.Float64}).filter(pl.col("drums") > 0.5)
    serving = pl.DataFrame([
        {"warehouse": w, "customer": c, "drums": sum(s[w, c, t].X for t in T)}
        for w in REGIONS for c in REGIONS
    ], schema={"warehouse": pl.String, "customer": pl.String, "drums": pl.Float64}).filter(pl.col("drums") > 0.5)
    cap_tbl = pl.DataFrame([
        {"day": t, "factory": i, "capacity": known_cap(i, t) + sum(add[i, g].X for g in f_grid if g + FACTORY_LEAD <= t)}
        for i in REGIONS for t in T
    ])
    stock = pl.DataFrame([{"day": t, "warehouse": w, "stock": I[w, t].X} for w in REGIONS for t in T])
    cash = np.array([C[t].X for t in [t0] + T])
    production = pl.DataFrame([
        {"day": t, "factory": i, "drums": sum(f[i, w, t].X for w in REGIONS if (i, w, t) in f)}
        for i in REGIONS for t in T
    ])
    ships = pl.DataFrame([{"day": t, "factory": i, "warehouse": w, "drums": f[i, w, t].X}
                          for (i, w, t) in lanes if f[i, w, t].X > 1e-6],
                         schema={"day": pl.Int64, "factory": pl.String, "warehouse": pl.String, "drums": pl.Float64})
    return Result(name, C[END_DAY].X, builds, daily, lane_tbl, serving, cash, cap_tbl, stock,
                  gap, production, ships)
