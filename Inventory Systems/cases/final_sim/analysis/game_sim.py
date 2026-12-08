"""Day-by-day simulation of the supply chain game from day 730, and the settings layer.

The MILP (location_model.py) plans builds and daily flows on *expected* demand. The game is run by
*settings*: capacity and warehouse orders, an order point R and quantity Q per factory -> warehouse
lane, and which warehouse may serve which region. This module

* turns a MILP solution into game settings (`settings_from_plan`);
* replays our own settings from the transaction history (`our_settings`);
* simulates any settings on a demand path (`simulate`), with the game's rules as read from the
  exports and the game's menus;
* draws demand scenarios from what was known on day 730 (`scenarios_730`).

Game rules used (checked against the exports in ../tools/nd9, see reconstruction.ipynb):
* a factory makes one batch at a time at its full capacity rate; the batch is paid when it starts
  ($1,500 + $1,000 a drum) and leaves on trucks when it is finished (200 drums a truck);
* a lane starts a batch when the factory is free and the warehouse's inventory position
  (on hand + on trucks + in production for it) is at or below the order point R;
  if several lanes of one factory qualify, the one furthest below its R goes first (assumption);
* new capacity is online 90 days after the order, a new warehouse 60 days after;
* orders go to the nearest allowed warehouse that can fill them ("nearest" policy); an order that
  cannot be filled waits one day, then whatever is still missing is lost;
* holding $100 a drum a year on warehouse stock, interest 10% a year on positive cash.

Assumptions not documented by the game (labelled in the write-up): order sizes 3-12 drums for the
smooth regions (as in tools/endsim*.js), Entworpe orders of 250; tie-breaks between equally near
warehouses follow the region order; whether an order can be part-filled is a switch (`partfill`).
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field

import numpy as np
import polars as pl
from scipy.optimize import curve_fit

import location_model as lm

R_ = lm.REGIONS
IDX = {r: k for k, r in enumerate(R_)}
ORDER_MIN, ORDER_MAX = 3, 12  # drums per order, smooth regions (tools/endsim*.js)
SPIKE = 250
ALWAYS = 10_000  # added to an order point so the factory never waits (the plan runs it at capacity)
FULL = 0.98  # share of capacity used in a block above which the plan counts as running at capacity


@dataclass
class Settings:
    """Game settings as a schedule of changes. Days are game days (fractions allowed)."""
    name: str
    capacity: list[tuple[float, str, float]] = field(default_factory=list)  # (day, factory, drums/day added)
    warehouses: list[tuple[float, str]] = field(default_factory=list)  # (day ordered, region)
    lanes: list[tuple[float, str, str, float, float]] = field(default_factory=list)  # (day, factory, wh, R, Q)
    serve: list[tuple[float, str, str, bool]] = field(default_factory=list)  # (day, warehouse, region, allow)

    def n_actions(self) -> int:
        """Settings changes, counted as the game counts them: one per field changed."""
        n = len(self.capacity) + len(self.warehouses) + len(self.serve)
        last = {}
        for d, i, w, r, q in sorted(self.lanes):
            pr, pq = last.get((i, w), (None, None))
            n += (r != pr) + (q != pq)
            last[(i, w)] = (r, q)
        return n


# --------------------------------------------------------------------------- demand known on day 730

def _sinusoid(t, level, amp, phase):
    return level + amp * np.sin(2 * np.pi * t / 365 + phase)


def noise_730(df: pl.DataFrame) -> dict:
    """Noise model from days <= 730 only, as the team used it then.

    Calopeia: sigma = k*sqrt(level) (k from the residuals around the sinusoid).
    Sorange: constant sigma (residuals around the trend from day 640); the team's statement:
    it was assumed constant at day 730 and re-estimated later.
    Tyran, Fardo: constant sigma (days 670-730). Entworpe: daily spike probability p (days 645-730).
    """
    fit = df.filter(pl.col("day") <= lm.START_DAY)
    t = fit["day"].to_numpy().astype(float)
    y = fit["Calopeia"].to_numpy().astype(float)
    p, _ = curve_fit(_sinusoid, t, y, p0=[40, 30, -1.5])
    f = np.clip(_sinusoid(t, *p), 0, None)
    k_cal = float(np.sqrt(np.mean((y - f) ** 2 / np.maximum(f, 1))))
    s = fit.filter(pl.col("day") >= 640)
    b = np.polyfit(s["day"].to_numpy(), s["Sorange"].to_numpy(), 1)
    sd_sor = float(np.std(s["Sorange"].to_numpy() - np.clip(np.polyval(b, s["day"].to_numpy()), 0, None)))
    flat = fit.filter(pl.col("day") >= 670)
    return {"k_cal": k_cal, "sd_sor": sd_sor, "sd_tyr": float(flat["Tyran"].std()),
            "sd_far": float(flat["Fardo"].std()),
            "p_ent": float((fit.filter(pl.col("day") >= 645)["Entworpe"] > 0).mean())}


def _count(rng, mu, var):
    """Integer demand with mean mu and variance var: negative binomial if var > mu, else rounded normal."""
    mu = np.maximum(mu, 0.0)
    out = np.zeros_like(mu)
    nb = var > mu + 1e-9
    m, v = mu[nb], var[nb]
    pos = m > 0
    tmp = np.zeros_like(m)
    tmp[pos] = rng.negative_binomial(m[pos] ** 2 / (v[pos] - m[pos]), m[pos] / v[pos])
    out[nb] = tmp
    nn = ~nb
    out[nn] = np.clip(np.round(mu[nn] + np.sqrt(var[nn]) * rng.standard_normal(nn.sum())), 0, None)
    return out


def scenarios_730(df: pl.DataFrame, n: int, seed: int = 0) -> np.ndarray:
    """n demand paths (n x 5 x 730, days 731-1460) around the day-730 forecast, with the day-730 noise."""
    mean = lm.expected_demand(df, 0, lm.START_DAY)
    nz = noise_730(df)
    ramp = lm.wind_down(lm.DAYS)
    rng = np.random.default_rng(seed)
    out = np.zeros((n, 5, len(lm.DAYS)), dtype=np.int64)
    for s in range(n):
        mu = mean["Calopeia"]
        out[s, 0] = _count(rng, mu, nz["k_cal"] ** 2 * mu)
        out[s, 1] = _count(rng, mean["Sorange"], np.full(len(mu), nz["sd_sor"] ** 2) * ramp ** 2)
        out[s, 2] = _count(rng, mean["Tyran"], np.full(len(mu), nz["sd_tyr"] ** 2) * ramp ** 2)
        out[s, 4] = _count(rng, mean["Fardo"], np.full(len(mu), nz["sd_far"] ** 2) * ramp ** 2)
        out[s, 3] = SPIKE * (rng.random(len(mu)) < nz["p_ent"] * ramp)
    return out


def actual_demand(df: pl.DataFrame) -> np.ndarray:
    a = df.filter(pl.col("day").is_between(lm.DAYS[0], lm.DAYS[-1])).sort("day")
    return np.stack([a[r].to_numpy().astype(np.int64) for r in R_])


# --------------------------------------------------------------------------- simulation

def _dist_order(w_list):
    """Warehouses sorted nearest-first for each customer region (fulfilment cost, then region order)."""
    return {c: sorted(w_list, key=lambda w: (lm.FULFILLMENT[lm.relation(w, c)], IDX[w])) for c in R_}


def simulate(st: Settings, demand: np.ndarray, seed: int = 0, partfill: bool = True, record: bool = False,
             stop_at: int | None = None) -> dict:
    """Run settings `st` on one demand path (5 x 730). Returns end cash, lost/sold per region, and
    (with record=True) daily cash, stock and batch starts. With stop_at=t, stops at the end of day t and
    returns {"state": lm.State}: what a re-plan on day t starts from. The run up to day t depends only on
    settings dated up to t, the demand up to t and the seed."""
    rng = np.random.default_rng(seed)
    cash = float(lm.START_CASH)
    stock = {w: 0.0 for w in R_}
    stock["Calopeia"] = float(lm.START_STOCK["Calopeia"])
    opened = {w: (w in lm.START_WAREHOUSES) for w in R_}
    open_at = {}
    allow = {(w, c): (w == "Calopeia" and c == "Calopeia") for w in R_ for c in R_}
    lanes = {}  # (i, w) -> [R, Q]
    base = {i: lm.START_CAPACITY.get(i, 0.0) for i in R_}
    caps = {i: [] for i in R_}  # (online time, drums/day added)
    has_factory = {i: i in lm.START_CAPACITY for i in R_}
    trucks = []  # (arrive, wh, q)
    fac = {i: None for i in R_}  # current batch: [fin, wh, q]
    wip = {w: 0.0 for w in R_}
    in_transit = {w: 0.0 for w in R_}
    acc = dict.fromkeys(["revenue", "fulfilment", "production", "setup", "trucks", "holding", "interest",
                         "builds"], 0.0)  # cash flows by kind, $ (costs negative)

    # one sorted event list for settings and build orders
    ev = []
    for d, i, k in st.capacity:
        ev.append((d, 0, ("cap", i, k)))
    for d, w in st.warehouses:
        ev.append((d, 1, ("wh", w)))
    for d, i, w, r, q in st.lanes:
        ev.append((d, 2, ("lane", i, w, r, q)))
    for d, w, c, a in st.serve:
        ev.append((d, 3, ("serve", w, c, a)))
    ev.sort(key=lambda e: (e[0], e[1]))
    ei = 0
    cap_online = []  # times when capacity comes online (to wake idle factories)

    def rate(i, t):
        return base[i] + sum(k for t0, k in caps[i] if t0 <= t)

    def finish(i, t, q):
        steps = caps[i]
        left = q
        while True:
            r = rate(i, t)
            nxt = min((t0 for t0, _ in steps if t0 > t + 1e-12), default=math.inf)
            if r > 0 and (nxt - t) * r >= left:
                return t + left / r
            if r > 0:
                left -= (nxt - t) * r
            if nxt == math.inf:
                return math.inf
            t = nxt

    def position(w):
        return stock[w] + in_transit[w] + wip[w]

    def try_start(i, t):
        if fac[i] is not None or rate(i, t) <= 0 or t >= lm.END_DAY:
            return
        best, gap = None, None
        for (fi, w), (r, q) in lanes.items():
            if fi != i or q <= 0:
                continue
            g = r - position(w)
            if g >= 0 and (gap is None or g > gap):
                best, gap = (w, q), g
        if best is None:
            return
        w, q = best
        nonlocal cash
        cash -= lm.BATCH_SETUP + lm.PRODUCTION * q
        acc["setup"] -= lm.BATCH_SETUP
        acc["production"] -= lm.PRODUCTION * q
        fac[i] = [finish(i, t, q), w, q]
        wip[w] += q
        if record:
            starts.append((t, i, w, q))

    near = _dist_order(R_)
    lost = np.zeros(5)
    sold = np.zeros(5)
    made = 0.0
    starts, cash_path, stock_path, lost_path, sold_path = [], [], [], [], []
    backlog = []  # (region index, qty) from yesterday
    hold, grow = lm.HOLD_PER_DAY, lm.DAILY_GROWTH

    def apply_events(until):
        nonlocal ei, cash
        while ei < len(ev) and ev[ei][0] <= until:
            d, _, e = ev[ei]
            ei += 1
            if e[0] == "cap":
                _, i, k = e
                cost = lm.CAPACITY_COST * k
                if not has_factory[i]:
                    cost += lm.FACTORY_BUILD
                    has_factory[i] = True
                cash -= cost
                acc["builds"] -= cost
                caps[i].append((d + lm.FACTORY_LEAD, k))
                cap_online.append(d + lm.FACTORY_LEAD)
            elif e[0] == "wh":
                _, w = e
                cash -= lm.WAREHOUSE_BUILD
                acc["builds"] -= lm.WAREHOUSE_BUILD
                open_at[w] = d + lm.WAREHOUSE_LEAD
                for c in R_:  # a new warehouse serves every region until told otherwise
                    allow[(w, c)] = True
            elif e[0] == "lane":
                _, i, w, r, q = e
                lanes[(i, w)] = [r, q]
            else:
                _, w, c, a = e
                allow[(w, c)] = a

    apply_events(lm.START_DAY + 1 - 1e-9)  # day-730 decisions (paid on day 730)
    for k, d in enumerate(lm.DAYS):
        t0 = d - 1
        acc["interest"] += max(cash, 0.0) * (grow - 1)
        cash += max(cash, 0.0) * (grow - 1)
        for w, ta in list(open_at.items()):
            if ta <= d and not opened[w]:
                opened[w] = True
        # wake-up times inside the day: day start and capacity arrivals
        wake = sorted({t0} | {c for c in cap_online if t0 < c <= d})
        for tw in wake:
            apply_events(tw)
            for i in R_:
                try_start(i, tw)
        # batch completions inside the day (each may start the next batch)
        while True:
            nxt = min(((fac[i][0], i) for i in R_ if fac[i] is not None), default=(math.inf, None))
            if nxt[0] > d:
                break
            tf, i = nxt
            apply_events(tf)
            _, w, q = fac[i]
            fac[i] = None
            wip[w] -= q
            made += q
            rel = lm.relation(i, w)
            cash -= lm.TRUCK_COST[rel] * math.ceil(q / 200)
            acc["trucks"] -= lm.TRUCK_COST[rel] * math.ceil(q / 200)
            trucks.append((tf + lm.TRUCK_DAYS[rel], w, q))
            in_transit[w] += q
            try_start(i, tf)
        apply_events(d)
        # arrivals (a truck reaching a warehouse not yet open waits there)
        keep = []
        for ta, w, q in trucks:
            if ta <= d and opened[w]:
                stock[w] += q
                in_transit[w] -= q
            else:
                keep.append((ta, w, q))
        trucks = keep
        # demand: yesterday's waiting orders first, then today's in random order
        dem = demand[:, k]
        orders = []
        for r in range(5):
            q = int(dem[r])
            if r == 3:
                orders += [(3, SPIKE)] * (q // SPIKE)
                continue
            while q > 0:
                s = min(q, int(rng.integers(ORDER_MIN, ORDER_MAX + 1)))
                orders.append((r, s))
                q -= s
        rng.shuffle(orders)
        wait = []
        for n_, batch in enumerate((backlog, orders)):
            for r, q in batch:
                c = R_[r]
                ws = [w for w in near[c] if opened[w] and allow[(w, c)]]
                w = next((x for x in ws if stock[x] >= q), None)
                got = q if w is not None else 0
                if w is None and (partfill or n_ == 0):
                    w = next((x for x in ws if stock[x] > 0), None)
                    got = 0 if w is None else min(q, stock[w])
                if got > 0:
                    stock[w] -= got
                    sold[r] += got
                    cash += got * (lm.PRICE - lm.FULFILLMENT[lm.relation(w, c)])
                    acc["revenue"] += got * lm.PRICE
                    acc["fulfilment"] -= got * lm.FULFILLMENT[lm.relation(w, c)]
                rest = q - got
                if rest > 0:
                    if n_ == 0:
                        lost[r] += rest
                    else:
                        wait.append((r, rest))
        backlog = wait
        cash -= hold * sum(stock.values())
        acc["holding"] -= hold * sum(stock.values())
        if stop_at is not None and d == stop_at:
            return {"state": _state(int(d), cash, stock, trucks, fac, base, caps, has_factory, open_at)}
        if record:
            cash_path.append(cash)
            stock_path.append([stock[w] for w in R_])
            lost_path.append(lost.copy())
            sold_path.append(sold.copy())
    for r, q in backlog:  # orders still waiting at the end are lost
        lost[r] += q
    out = {"name": st.name, "end_cash": cash, "lost": lost, "sold": sold, "made": made, "acc": acc,
           "left": sum(stock.values()) + sum(in_transit.values()) + sum(wip.values())}
    if record:
        out |= {"cash": np.array(cash_path), "stock": np.array(stock_path), "starts": starts,
                "lost_cum": np.array(lost_path), "sold_cum": np.array(sold_path)}
    return out


def _state(d, cash, stock, trucks, fac, base, caps, has_factory, open_at) -> lm.State:
    """lm.State at the end of day d, from the simulator's variables."""
    wh = {w: 0 for w in lm.START_WAREHOUSES} | {w: math.ceil(t) for w, t in open_at.items()}
    arr = {}

    def put(w, ta, q):
        day = max(math.ceil(ta - 1e-9), wh.get(w, lm.END_DAY + 1), d + 1)
        if day <= lm.END_DAY:
            arr[(w, day)] = arr.get((w, day), 0.0) + q

    for ta, w, q in trucks:
        put(w, ta, q)
    for i, b in fac.items():
        if b is not None:
            fin, w, q = b
            put(w, fin + lm.TRUCK_DAYS[lm.relation(i, w)], q)
    cap = {i: ([(0, base[i])] if base[i] > 0 else []) + [(math.ceil(t - 1e-9), k) for t, k in caps[i]] for i in R_}
    return lm.State(d, float(cash), dict(stock), arr, cap, {i for i in R_ if has_factory[i]}, wh,
                    {w: t - lm.WAREHOUSE_LEAD for w, t in open_at.items()})


# --------------------------------------------------------------------------- settings: ours

def our_settings(history=None) -> Settings:
    """Our settings, replayed from the transaction history (mistakes included)."""
    history = history if history is not None else lm.OUR_HISTORY
    st = Settings("our settings")
    lane_now = {}
    cap_total = dict(lm.START_CAPACITY)
    for d, what, val in history:
        v = val.replace(",", "")
        if what.startswith("Schedule factory capacity change in "):
            i = what.rsplit(" ", 1)[1]
            new = float(v)
            st.capacity.append((d, i, new - cap_total.get(i, 0.0)))
            cap_total[i] = new
        elif what.startswith("Schedule warehouse in "):
            st.warehouses.append((d, what.rsplit(" ", 1)[1]))
        elif what.startswith("Order point: ") or what.startswith("Order quantity: "):
            lane = what.split(": ", 1)[1]
            i = lane.split(" factory")[0]
            w = lane.split("to ")[1].split(" warehouse")[0]
            r, q = lane_now.get((i, w), (0.0, 0.0))
            if what.startswith("Order point"):
                r = float(v)
            else:
                q = float(v)
            lane_now[(i, w)] = (r, q)
            st.lanes.append((d, i, w, r, q))
        elif what.startswith("Satisfy demand in "):
            c = what.split("Satisfy demand in ")[1].split(" from")[0]
            w = what.split("from ")[1].split(" warehouse")[0]
            st.serve.append((d, w, c, v == "allow"))
    return st


# --------------------------------------------------------------------------- settings: from a MILP plan

def settings_from_plan(res, name: str, safety: float, q, block: int = lm.BUILD_GRID,
                       sigma: dict | None = None, serve_share: float = 0.005, always: bool = True,
                       lookahead: int = 0) -> Settings:
    """Game settings that follow a MILP solution (needs res.ships).

    * builds: the MILP's capacity and warehouse orders, on the same days;
    * serving: a warehouse may serve a region if the MILP sends it at least `serve_share` of that
      region's demand (everything else blocked); the nearest allowed warehouse with stock fills an order;
    * lanes: each warehouse is fed by the factory that sends it the most in the MILP, re-chosen every
      `block` days (a lane stays on until another factory takes over or the plan stops shipping);
    * order point, updated every `block` days (base stock): R = planned inflow per day x (truck days
      + batch time) + the MILP's planned stock at that warehouse + `safety` x sigma x sqrt(lead time);
      the safety term falls with the end-of-game ramp. Where the MILP runs the factory at capacity
      in that block (at least FULL of it), ALWAYS is added, so the factory never waits; the lanes of
      one factory then share its output by how far each warehouse is below its target; with `lookahead`
      > 0, also where the MILP runs it at capacity in any block starting within `lookahead` days (idle time
      cannot be made up: do not idle a factory the plan will soon need at full capacity), and a warehouse
      the plan supplies only after a few days (stock on hand covers the first) keeps its lane meanwhile;
    * order quantity Q = `q` (one number, or one per factory); Q = 0 once the plan's last shipment on the lane can no longer be made.
    """
    st = Settings(name)
    for row in res.builds.sort("day").iter_rows(named=True):
        if row["what"] == "warehouse":
            st.warehouses.append((row["day"] + 0.1, row["region"]))
        elif row["drums/day"]:
            st.capacity.append((row["day"] + 0.1, row["region"], row["drums/day"]))
    tot = res.daily.group_by("region").agg(pl.col("demand").sum())
    tot = dict(zip(tot["region"], tot["demand"]))
    for row in res.serving.iter_rows(named=True):
        w, c = row["warehouse"], row["customer"]
        if row["drums"] >= serve_share * tot[c]:
            st.serve.append((lm.START_DAY + 0.1, w, c, True))
    allowed = {(w, c) for _, w, c, _ in st.serve}
    built = sorted({w for _, w in st.warehouses} | lm.START_WAREHOUSES, key=IDX.get)
    for w in built:  # block what the plan does not use (a new warehouse serves all regions by default)
        for c in R_:
            if (w, c) not in allowed:
                st.serve.append((lm.START_DAY + 0.2, w, c, False))
    flows = {}
    for r in res.ships.iter_rows(named=True):
        flows[(r["factory"], r["warehouse"], r["day"])] = r["drums"]
    stock = {(r["warehouse"], r["day"]): r["stock"] for r in res.stock.iter_rows(named=True)}
    cap = {(r["factory"], r["day"]): r["capacity"] for r in res.capacity.iter_rows(named=True)}
    sig = sigma or {}
    made = {(r["factory"], r["day"]): r["drums"] for r in res.production.iter_rows(named=True)}

    def at_capacity(i, days):
        c = sum(cap.get((i, t), 0.0) for t in days)
        return c > 0 and sum(made.get((i, t), 0.0) for t in days) >= FULL * c

    ramp = dict(zip(lm.DAYS.tolist(), lm.wind_down(lm.DAYS)))
    inflow = {w: {} for w in built}  # w -> {factory: drums} per block
    for w in built:
        last = max((t for (i, ww, t), x in flows.items() if ww == w and x > 0.5), default=None)
        main, on = None, False
        for b0 in range(lm.START_DAY, lm.END_DAY, block):
            days = list(range(max(b0, lm.DAYS[0]), min(b0 + block, lm.END_DAY + 1)))
            src = {}
            for i in R_:
                x = sum(flows.get((i, w, t), 0.0) for t in days)
                if x > 0.5:
                    src[i] = x
            if src:
                new_main = max(src, key=src.get)
                if main is not None and new_main != main and on:
                    st.lanes.append((b0 + 0.3, main, w, 0.0, 0.0))
                main = new_main
            if main is None and lookahead > 0:  # no shipment yet (stock on hand covers it): keep the lane of
                ahead_src = {}                 # the factory that will supply w within `lookahead` days
                for i in R_:
                    x = sum(flows.get((i, w, tt), 0.0) for tt in range(b0, b0 + lookahead))
                    if x > 0.5:
                        ahead_src[i] = x
                if ahead_src:
                    main = max(ahead_src, key=ahead_src.get)
            if main is None:
                continue
            qf = q[main] if isinstance(q, dict) else q
            t = days[0]
            rate = cap.get((main, t), 0.0)
            if rate <= 0:  # factory not online yet: keep the lane ready for when it is
                rate = max(cap.get((main, lm.END_DAY), 0.0), 1.0)
            L = lm.TRUCK_DAYS[lm.relation(main, w)]
            lead = L + qf / rate
            per_day = sum(src.values()) / len(days) if src else 0.0
            stop = last is None or t > last - qf / rate
            if stop:
                if on:
                    st.lanes.append((b0 + 0.3, main, w, 0.0, 0.0))
                    on = False
                continue
            s_w = sig.get(w, 0.0)
            s_w = float(s_w[t - lm.DAYS[0]]) if isinstance(s_w, np.ndarray) else s_w  # sigma by day, or one number
            rp = per_day * lead + stock.get((w, t), 0.0) + safety * ramp.get(t, 1.0) * s_w * math.sqrt(lead)
            ahead = [list(range(b, min(b + block, lm.END_DAY + 1))) for b in range(b0, b0 + max(lookahead, 1), block)]
            if always and any(at_capacity(main, dd) for dd in ahead):
                rp += ALWAYS
            st.lanes.append((b0 + 0.3, main, w, float(round(rp)), qf))
            on = True
    return st


def warehouse_sigma(res, df: pl.DataFrame) -> dict:
    """Daily demand sigma each warehouse faces in the plan (regions it serves, by share), from day-730 noise."""
    nz = noise_730(df)
    mean = lm.expected_demand(df, 0, lm.START_DAY)
    var_r = {"Calopeia": nz["k_cal"] ** 2 * float(np.mean(mean["Calopeia"])), "Sorange": nz["sd_sor"] ** 2,
             "Tyran": nz["sd_tyr"] ** 2, "Fardo": nz["sd_far"] ** 2,
             "Entworpe": SPIKE ** 2 * nz["p_ent"] * (1 - nz["p_ent"])}
    tot = res.serving.group_by("customer").agg(pl.col("drums").sum())
    tot = dict(zip(tot["customer"], tot["drums"]))
    out = {}
    for row in res.serving.iter_rows(named=True):
        share = row["drums"] / tot[row["customer"]]
        out[row["warehouse"]] = out.get(row["warehouse"], 0.0) + (share ** 2) * var_r[row["customer"]]
    return {w: math.sqrt(v) for w, v in out.items()}


# --------------------------------------------------------------------------- re-planning as the game goes

def noise_at(df: pl.DataFrame, t: int, sorange: str = "sqrt") -> dict:
    """Noise model from days <= t (noise_730 for any day).

    sorange="sqrt": Sorange sigma = k_sor * sqrt(trend level) (what the data show);
    sorange="const": one sigma for Sorange (the team's assumption). Calopeia sigma = k_cal * sqrt(level);
    Tyran, Fardo constant (days 670..t); Entworpe daily 250-order probability (days 645..t)."""
    fit = df.filter(pl.col("day") <= t)
    tt = fit["day"].to_numpy().astype(float)
    y = fit["Calopeia"].to_numpy().astype(float)
    p, _ = curve_fit(_sinusoid, tt, y, p0=[40, 30, -1.5])
    f = np.clip(_sinusoid(tt, *p), 0, None)
    s = fit.filter(pl.col("day") >= 640)
    x, ys = s["day"].to_numpy(), s["Sorange"].to_numpy().astype(float)
    trend = np.clip(np.polyval(np.polyfit(x, ys, 1), x), 0, None)
    flat = fit.filter(pl.col("day") >= 670)
    return {"t": t, "sorange": sorange,
            "k_cal": float(np.sqrt(np.mean((y - f) ** 2 / np.maximum(f, 1)))),
            "k_sor": float(np.sqrt(np.mean((ys - trend) ** 2 / np.maximum(trend, 1)))),
            "sd_sor": float(np.std(ys - trend)),
            "sd_tyr": float(flat["Tyran"].std()), "sd_far": float(flat["Fardo"].std()),
            "p_ent": float((fit.filter(pl.col("day") >= 645)["Entworpe"] > 0).mean())}


def region_var(nz: dict, region: str, mu: np.ndarray) -> np.ndarray:
    """Variance of daily demand around mean mu under noise model nz (flat sigmas fall with the ramp)."""
    ramp = lm.wind_down(lm.DAYS)
    if region == "Calopeia":
        return nz["k_cal"] ** 2 * mu
    if region == "Sorange":
        return nz["k_sor"] ** 2 * mu if nz["sorange"] == "sqrt" else nz["sd_sor"] ** 2 * ramp ** 2
    if region == "Entworpe":
        return SPIKE ** 2 * nz["p_ent"] * (1 - nz["p_ent"]) * ramp
    return nz["sd_tyr" if region == "Tyran" else "sd_far"] ** 2 * ramp ** 2


def warehouse_sigma_days(res, nz: dict) -> dict:
    """Daily demand sigma each warehouse faces, by day (array over DAYS): the regions it serves in the
    plan, by share, with the plan's expected demand and noise model nz. A plan that starts after day 730
    (lm.solve_from) gives sigma from its first day; earlier days repeat that value (never used)."""
    tot = res.serving.group_by("customer").agg(pl.col("drums").sum())
    tot = dict(zip(tot["customer"], tot["drums"]))
    mu = {}
    for r in R_:
        d = res.daily.filter(pl.col("region") == r).sort("day")
        x = d["demand"].to_numpy().astype(float)
        mu[r] = np.concatenate([np.full(len(lm.DAYS) - len(x), x[0] if len(x) else 0.0), x])
    out = {}
    for row in res.serving.iter_rows(named=True):
        c = row["customer"]
        share = row["drums"] / tot[c] if tot[c] > 0 else 0.0
        out[row["warehouse"]] = out.get(row["warehouse"], 0.0) + share ** 2 * region_var(nz, c, mu[c])
    return {w: np.sqrt(v) for w, v in out.items()}


def scenarios_at(df: pl.DataFrame, t: int, n: int, seed: int, nz: dict) -> np.ndarray:
    """n demand paths (n x 5 x 730): actual demand for days <= t, the day-t forecast + noise nz after."""
    mean = lm.expected_demand(df, 0, t)
    act = actual_demand(df)
    past = lm.DAYS <= t
    rng = np.random.default_rng(seed)
    out = np.zeros((n, 5, len(lm.DAYS)), dtype=np.int64)
    for s in range(n):
        for r, reg in enumerate(R_):
            if reg == "Entworpe":
                draw = SPIKE * (rng.random(len(lm.DAYS)) < nz["p_ent"] * lm.wind_down(lm.DAYS))
            else:
                draw = _count(rng, mean[reg], region_var(nz, reg, mean[reg]))
            out[s, r] = np.where(past, act[r], draw)
    return out


def splice(st: Settings, part: Settings, t: float, t_next: float) -> None:
    """Append to st the settings of `part` (made on re-plan day t) that apply from t to t_next.

    Builds ordered in [t, t_next); serving rules from t (and again right after any warehouse ordered in
    the window, since ordering one opens it to every region); lane state at t, then its changes in the window;
    lanes running in st but not in `part` at t are switched off at t."""
    for d, i, k in part.capacity:
        if t <= d < t_next:
            st.capacity.append((d, i, k))
    new_wh = [(d, w) for d, w in part.warehouses if t <= d < t_next]
    st.warehouses += new_wh
    rules = {(w, c): a for _, w, c, a in sorted(part.serve)}
    stamps = [t + 0.2] + [d + 0.05 for d, _ in new_wh]
    for s in stamps:
        st.serve += [(s, w, c, a) for (w, c), a in rules.items()]
    state_new, state_old = {}, {}
    for d, i, w, r, q in sorted(part.lanes):
        if d <= t + 0.3:
            state_new[(i, w)] = (r, q)
    for d, i, w, r, q in sorted(st.lanes):
        state_old[(i, w)] = (r, q)
    for (i, w), (r, q) in state_old.items():
        if q > 0 and state_new.get((i, w), (0, 0))[1] <= 0:
            st.lanes.append((t + 0.3, i, w, 0.0, 0.0))
    for (i, w), (r, q) in state_new.items():
        if (r, q) != state_old.get((i, w)):
            st.lanes.append((t + 0.3, i, w, r, q))
    st.lanes += [(d, i, w, r, q) for d, i, w, r, q in part.lanes if t + 0.3 < d < t_next]
    st.lanes.sort()


def roll_solves(df: pl.DataFrame, every: int, first, cached, last: int = lm.WIND_DOWN - 1,
                time_limit: float = 120, mip_gap: float = 2e-3) -> dict:
    """MILP re-solved every `every` days from day 730 to `last` (as lm.rolling_plan, with daily lane flows):
    on day t, demand refitted on data up to t, builds before t fixed to those already committed; the builds
    dated t .. t+every-1 are committed. `first`: the day-730 solve (with ships). `cached(name, fn)` stores each
    solve, so the chain runs once. Returns {t: Result}."""
    committed = lm.Network()
    days = list(range(lm.START_DAY, last + 1, every))
    out = {}
    for k, t in enumerate(days):
        if k == 0:
            res = first
        else:
            fixed = lm.Network({r: list(v) for r, v in committed.capacity.items()}, dict(committed.warehouses))
            res = cached(f"rollsim_{every}_{t}", lambda fixed=fixed, t=t: lm.solve(
                lm.demand_known_at(df, t), fixed=fixed, commit_before=t, name=f"rollsim {every} @{t}",
                time_limit=time_limit, mip_gap=mip_gap))
        until = days[k + 1] if k + 1 < len(days) else lm.END_DAY + 1
        for row in res.builds.filter((pl.col("day") >= t) & (pl.col("day") < until)).iter_rows(named=True):
            if row["what"] == "warehouse":
                committed.warehouses[row["region"]] = row["day"]
            elif row["drums/day"]:
                committed.capacity.setdefault(row["region"], []).append((row["day"], row["drums/day"]))
        out[t] = res
    return out


def rolling_settings(solves: dict, df: pl.DataFrame, sorange: str, z: float, q, name: str,
                     every: int) -> tuple[Settings, list[dict]]:
    """Settings from re-planning every `every` days: on each re-plan day t (key of `solves`, the MILP
    re-solved on data up to t with earlier builds fixed), the order points are recalculated from that
    solve with the noise refitted on data up to t (Sorange: `sorange`) and safety factor z, and kept
    until the next re-plan. Returns the settings (no stop days yet) and a log of order points per re-plan."""
    st = Settings(name)
    days = sorted(solves)
    log = []
    for k, t in enumerate(days):
        res = solves[t]
        nz = noise_at(df, t, sorange)
        part = settings_from_plan(res, name, z, q, sigma=warehouse_sigma_days(res, nz))
        splice(st, part, t, days[k + 1] if k + 1 < len(days) else lm.END_DAY + 1)
        state = {}
        for d, i, w, r, qq in sorted(part.lanes):
            if d <= t + 0.3:
                state[(i, w)] = (r, qq)
        for (i, w), (r, qq) in sorted(state.items()):
            if qq > 0:
                log.append({"re-plan day": t, "factory": i, "warehouse": w, "order point": r, "quantity": qq})
    return st, log


def _copy(st: Settings) -> Settings:
    return Settings(st.name, list(st.capacity), list(st.warehouses), list(st.lanes), list(st.serve))


def state_roll(df: pl.DataFrame, demand: np.ndarray, seed: int, every: int, first, z: float, q: dict,
               start_stops: dict[str, float], factories, sorange: str = "sqrt", candidates=None,
               n_tune: int = 10, n_stops: int = 20, stop_day: int = 1360, time_limit: float = 120,
               mip_gap: float = 2e-3, threads: int = 0, lookahead: int = 30, early: bool = True,
               serve_share: float = 0.005) -> dict:
    """Re-planning inside the game: on each re-plan day t (730, 730 + every, ... up to 1420)

    * simulate the settings so far on `demand` with order splits `seed` up to day t, and read the state
      (stock, goods on trucks and in production, capacity and warehouses built or ordered, cash);
    * re-solve the MILP from that state (lm.solve_from) on the demand refitted on data up to t;
    * order points from that solve, sigma refitted on data up to t; z and Q fixed, or, with
      `candidates` [(z, q), ...], the pair with the best mean end cash on n_tune paths drawn from day t
      (actual demand up to t, so the run up to t is the one played, then the day-t forecast + noise);
    * keep these settings until the next re-plan.
    On re-plan day `stop_day` the end-of-game stop days are tuned the same way (n_stops paths from that day)
    and kept. Day 730 uses `first` (the day-730 solve: the game's start state). Returns the settings with
    stops, the stops, and a log per re-plan day."""
    days = list(range(lm.START_DAY, lm.WIND_DOWN, every))
    st = Settings(f"state re-plan {every}, seed {seed}")
    stops = dict(start_stops)
    log = []
    for k, t in enumerate(days):
        t_next = days[k + 1] if k + 1 < len(days) else lm.END_DAY + 1
        if k == 0:
            res, cash_t = first, float(lm.START_CASH)
        else:
            state = simulate(with_stops(st, stops), demand, seed=seed, stop_at=t)["state"]
            res = lm.solve_from(state, lm.demand_known_at(df, t), name=f"state {every} s{seed} @{t}",
                                time_limit=time_limit, mip_gap=mip_gap, threads=threads, early=early)
            cash_t = state.cash
        nz = noise_at(df, t, sorange)
        sig = warehouse_sigma_days(res, nz)
        zz, qq, vals = z, q, {}
        if candidates:
            scen = scenarios_at(df, t, n_tune, seed=10_000 + t, nz=nz)
            for zc, qc in candidates:
                trial = _copy(st)
                splice(trial, settings_from_plan(res, st.name, zc, qc, sigma=sig, lookahead=lookahead, serve_share=serve_share), t, lm.END_DAY + 1)
                vals[(zc, tuple(sorted(qc.items())))] = mean_cash(with_stops(trial, stops), scen, seed)
            (zz, qkey) = max(vals, key=vals.get)
            qq = dict(qkey)
        splice(st, settings_from_plan(res, st.name, zz, qq, sigma=sig, lookahead=lookahead, serve_share=serve_share), t, t_next)
        if t == stop_day:
            scen = scenarios_at(df, t, n_stops, seed=20_000 + t, nz=nz)
            stops, _ = tune_stops(st, scen, factories, stops, seed=seed)
        log.append({"seed": seed, "re-plan day": t, "cash": cash_t, "z": zz,
                    "Q": ", ".join(f"{i[:3]} {qq[i]}" for i in factories), "mip gap": res.gap,
                    "builds": res.builds.filter((pl.col("day") >= t) & (pl.col("day") < t_next) & (pl.col("cost $") > 0)).height})
    return {"settings": with_stops(st, stops), "stops": stops, "log": log}


# --------------------------------------------------------------------------- the simulation half of the plan

def with_stops(st: Settings, stops: dict[str, float], name: str | None = None) -> Settings:
    """Copy of `st` where every lane of factory i gets Q = 0 from day stops[i] (end-of-game stop)."""
    lanes = []
    for d, i, w, r, q in st.lanes:
        if i in stops and d >= stops[i]:
            continue
        lanes.append((d, i, w, r, q))
    for i, day in stops.items():
        for w in {w for _, ii, w, _, _ in st.lanes if ii == i}:
            lanes.append((day, i, w, 0.0, 0.0))
    return Settings(name or st.name, list(st.capacity), list(st.warehouses), sorted(lanes), list(st.serve))


def mean_cash(st: Settings, scen: np.ndarray, seed: int | None = None) -> float:
    """Mean end cash over the paths in scen; order splits seeded by path index, or all by `seed`."""
    return float(np.mean([simulate(st, scen[s], seed=s if seed is None else seed)["end_cash"] for s in range(len(scen))]))


def tune_stops(st: Settings, scen: np.ndarray, factories, start: dict[str, float],
               steps=(8, 4, 2, 1), lo: float = 1380, hi: float = 1460, seed: int | None = None) -> tuple[dict, float]:
    """Coordinate search for the end-of-game stop day of each factory (mean end cash on `scen`)."""
    best = dict(start)
    val = mean_cash(with_stops(st, best), scen, seed)
    for step in steps:
        improved = True
        while improved:
            improved = False
            for i in factories:
                for d in (best[i] - step, best[i] + step):
                    if not lo <= d <= hi:
                        continue
                    trial = best | {i: d}
                    v = mean_cash(with_stops(st, trial), scen, seed)
                    if v > val + 1:
                        best, val, improved = trial, v, True
    return best, val


# --------------------------------------------------------------------------- settings: the team's browser planner

def planner_settings(pj: dict, alt: str | None = None) -> Settings:
    """Settings of one plan from the browser planner's day-730 run (planner_run.mjs output).

    alt: 'fardo' (the Sorange + Fardo preset), 'search', 'localLean', ... ; default: the planner's winner.
    Builds on day 730 (the planner starts them as soon as cash allows: day 730 in its run); each lane's
    order point schedule, batch size, batch cut and stop day as the planner sets them; serving as its
    screen 6 ("serve region?" ticks): continent warehouses serve every served continent region,
    Fardo's warehouse serves Fardo only.
    """
    a = next(x for x in pj["alts"] if x["v"] == (alt or pj["winner"]))
    day = pj["inputs"]["startDay"]
    st = Settings(f"planner: {a['v']}")
    for b in a["buys"]:
        if b["kind"] == "wh":
            st.warehouses.append((day, R_[b["r"]]))
        else:  # 'fac' (new factory with its capacity) or 'cadd' (Calopeia capacity)
            st.capacity.append((day, R_[b["r"]], b["cap"]))
    for ln in a["lanes"]:
        if ln["mode"] != "truck":
            raise ValueError("mail lanes are not simulated")
        i, w = R_[ln["f"]], R_[ln["w"]]
        rop = [(ln["from"], ln["abs"])] if ln["abs"] is not None else [(r["day"], r["rop"]) for r in ln["rop"]]
        cut, stop = ln["reduceDay"], ln["stop"]
        changes = sorted({d for d, _ in rop} | ({cut} if cut is not None else set()))
        for d in changes:
            if stop is not None and d >= stop:
                break
            r = [v for dd, v in rop if dd <= d][-1]
            q = ln["smallQ"] if cut is not None and d >= cut else ln["Q"]
            st.lanes.append((float(d), i, w, float(r), float(q)))
        # a temporary Calopeia -> new-region lane runs until that region's own factory is online
        end = min(x for x in (stop, ln["planTo"] if i != w else None, ln["to"]) if x is not None)
        if end < lm.END_DAY:
            st.lanes.append((float(end), i, w, 0.0, 0.0))
    o = a["o"]
    served = [r == 0 or o[r] != "none" for r in range(5)]
    for w in ["Calopeia"] + [wh for _, wh in st.warehouses]:
        k = IDX[w]
        d = day if w == "Calopeia" else next(dd for dd, wh in st.warehouses if wh == w)
        for r, c in enumerate(R_):
            tick = served[r] and (lm.relation(w, c) != "island" or (k == 0 and o[r] == "remote"))
            st.serve.append((float(d), w, c, bool(tick)))
    st.lanes.sort()
    return st


def planner_scenarios(pj: dict, n: int, seed: int = 0) -> np.ndarray:
    """n demand paths (n x 5 x 730, days 731-1460) from the planner's own forecast and noise:
    Poisson order arrivals, order sizes uniform on the planner's [min, max] per region."""
    rng = np.random.default_rng(seed)
    lam = np.array(pj["forecast"])[:, 1:len(lm.DAYS) + 1]  # planner day index 0 = day 730
    lam = np.pad(lam, ((0, 0), (0, len(lm.DAYS) - lam.shape[1])))
    out = np.zeros((n, 5, len(lm.DAYS)), dtype=np.int64)
    for s in range(n):
        for r, (a, b) in enumerate(pj["inputs"]["orderSizes"]):
            k = rng.poisson(lam[r] / ((a + b) / 2))
            out[s, r] = [rng.integers(a, b + 1, size=x).sum() for x in k]
    return out


def forecast_path(df: pl.DataFrame) -> np.ndarray:
    """The day-730 forecast as one demand path without noise (5 x 730): whole drums by cumulative
    rounding, so totals match the forecast; Entworpe a 250-drum order each time the expected total
    passes the next multiple of 250."""
    mean = lm.expected_demand(df, 0, lm.START_DAY)
    p_ent = noise_730(df)["p_ent"]
    mean["Entworpe"] = SPIKE * p_ent * lm.wind_down(lm.DAYS)
    out = np.zeros((5, len(lm.DAYS)), dtype=np.int64)
    for r, reg in enumerate(R_):
        unit = SPIKE if reg == "Entworpe" else 1
        cum = np.floor(np.cumsum(mean[reg]) / unit) * unit
        out[r] = np.diff(np.concatenate([[0], cum])).astype(np.int64)
    return out
