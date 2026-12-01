"""Merge the game's .xlsx exports into one clean CSV that Typst can read.

Reads unprocessed/*.xlsx (the files exactly as exported from the game) and
writes processed/daily.csv with one row per day (1–730), all integers:
    day         simulation day
    demand      drums demanded
    lost        drums of demand lost (not filled within 1 day)
    shipped     drums shipped from the warehouse to customers (an order can
                ship the day after it is placed, so shipped + lost = demand
                only over the whole period)
    warehouse   drums in the warehouse at end of day (time = day)
    in_transit  drums on a truck to the warehouse at end of day
    wip         drums in production at the factory at end of day
    cash_k      cash balance, thousands of $ (rounded by the game)

The inventory and WIP exports are event logs (fractional days, repeated
rows before/after each event, blanks); they are turned into end-of-day
snapshots. The mail column is dropped: it is empty (mail was never used).

Run from anywhere in the repo:  uv run python <path>/convert.py
"""

from pathlib import Path

import polars as pl

HERE = Path(__file__).parent
RAW = HERE / "unprocessed"
OUT = HERE / "processed"
DAYS = pl.DataFrame({"day": pl.int_range(1, 731, eager=True)})


def read(name: str, **kwargs) -> pl.DataFrame:
    return pl.read_excel(RAW / f"{name}.xlsx", **kwargs)


def daily(name: str, col: str) -> pl.DataFrame:
    """Exports with one row per day and a single (oddly named) value column."""
    df = read(name)
    return df.select(pl.col("day").cast(pl.Int64), pl.col(df.columns[1]).alias(col))


def end_of_day(events: pl.DataFrame) -> pl.DataFrame:
    """Event log (day may be fractional / repeated) -> value at end of each day."""
    snap = (
        events.sort("day", maintain_order=True)
        .with_columns(pl.col("day").ceil().cast(pl.Int64))
        .group_by("day", maintain_order=True)
        .last()
    )
    values = [c for c in snap.columns if c != "day"]
    return (
        DAYS.join(snap, on="day", how="left")
        .with_columns(pl.col(values).forward_fill().fill_null(0))
    )


demand = daily("Demand for each destination region.", "demand")
lost = daily("Lost demand for each destination region.", "lost")
shipped = daily(
    "Shipments for the Fast segment out of the Calopeia warehouse, "
    "for each destination region.",
    "shipped",
)
cash = daily("Plot of cash balance (thousands of dollars)", "cash_k")

# A blank on a whole-day row means the series is at 0 (e.g. warehouse empty);
# a blank on a fractional-day event row means "unchanged", so carry it forward.
fg = read(
    "Finished Goods Inventory at or destined for the warehouse in Calopeia, "
    "by current location",
    columns=["day", "warehouse", "truck"],  # skip the empty "mail" column
)
whole = pl.col("day") % 1 == 0
fg = end_of_day(
    fg.select(
        "day",
        *(
            pl.when(whole & pl.col(c).is_null()).then(0).otherwise(pl.col(c))
            .forward_fill().fill_null(0).alias(alias)
            for c, alias in (("warehouse", "warehouse"), ("truck", "in_transit"))
        ),
    )
)

wip = end_of_day(
    read("WIP inventory in the Calopeia factory, for each warehouse destination")
    .rename({"Calopeia": "wip"})
)

out = (
    DAYS.join(demand, on="day", how="left")
    .join(lost, on="day", how="left")
    .join(shipped, on="day", how="left")
    .join(fg, on="day", how="left")
    .join(wip, on="day", how="left")
    .join(cash, on="day", how="left")
    .cast(pl.Int64)
)

assert out.null_count().sum_horizontal().item() == 0
# Orders may wait up to 1 day for stock, so a drum demanded on day d can ship
# on day d+1: shipped + lost matches demand only in total, not day by day.
assert out["demand"].sum() == out["shipped"].sum() + out["lost"].sum()

OUT.mkdir(exist_ok=True)
out.write_csv(OUT / "daily.csv")
print(f"wrote {OUT / 'daily.csv'}: {out.height} days")
