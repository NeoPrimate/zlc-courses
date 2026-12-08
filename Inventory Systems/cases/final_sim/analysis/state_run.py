"""Simulate-then-re-solve runs for roll_sim.ipynb, in parallel (one process per order split and variant).

Each run is stored in model_cache/ under the name roll_sim.ipynb reads, so the notebook needs neither
Gurobi nor this script once the runs exist:  uv run python state_run.py  (from analysis/; about 45 min).
"""
import pickle
import re
import sys
from multiprocessing import Pool
from pathlib import Path

import polars as pl

import game_sim as gs
import location_model as lm

CACHE = Path(__file__).parent / "model_cache"
SEEDS = range(20)
FACTORIES = ["Calopeia", "Sorange", "Fardo"]
Q = {"Calopeia": 200, "Sorange": 400, "Tyran": 200, "Entworpe": 200, "Fardo": 200}
Q2 = {r: 200 for r in lm.REGIONS}
Q4 = {r: 400 for r in lm.REGIONS}
Z = 0.5  # chosen on day 730 (roll_sim.ipynb)
CANDIDATES = [(z, q) for z in [0.0, 0.5, 1.0, 1.65, 2.33] for q in [Q, Q2, Q4]]
VARIANTS = {"state_fixed": None, "state_tuned": CANDIDATES}


def path(variant, seed):
    return CACHE / (re.sub(r"[^A-Za-z0-9 ._()-]", "_", f"sim_{variant}_{seed}") + ".pkl")


def run(job):
    variant, seed = job
    p = path(variant, seed)
    if p.exists():
        return job, "cached"
    df = pl.read_excel(Path(__file__).parent / "../data/end_data/Demand for each destination region..xlsx")
    first = pickle.loads((CACHE / "flows_model plan.pkl").read_bytes())
    stops = pickle.loads((CACHE / "sim_plan_ Q Calopeia 200_ Sorange 400_ Fardo 200.pkl").read_bytes())["stops"]
    out = gs.state_roll(df, gs.actual_demand(df), seed=seed, every=30, first=first, z=Z, q=Q, start_stops=stops,
                        factories=FACTORIES, candidates=VARIANTS[variant], threads=2)
    p.write_bytes(pickle.dumps(out))
    return job, "done"


if __name__ == "__main__":
    jobs = [(v, s) for s in SEEDS for v in VARIANTS]
    with Pool(int(sys.argv[1]) if len(sys.argv) > 1 else 4) as pool:
        for job, status in pool.imap_unordered(run, jobs):
            print(job, status, flush=True)
