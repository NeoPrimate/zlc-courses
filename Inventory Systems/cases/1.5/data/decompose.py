"""Classical seasonal decomposition of daily demand (days 1–730).

Reads processed/daily.csv and writes processed/decomposition.csv with columns
    day, observed, trend, seasonal, resid
using statsmodels' seasonal_decompose (additive, period = 365 days).

plus seasonal_smooth (see below).

The trend is a centred 365-day moving average, so it only exists for the
middle year (days 183–548); trend and resid are left empty outside it.
Caveat: that leaves exactly ONE detrended value per day of the year, so the
seasonal component simply copies that day's noise and resid is ~constant.
seasonal_smooth is a 31-day circular moving average of the seasonal
component: the usable seasonal shape for forecasting.

Run:  uv run python <path>/decompose.py
"""

from pathlib import Path

import numpy as np
import polars as pl
from statsmodels.tsa.seasonal import seasonal_decompose

HERE = Path(__file__).parent
PERIOD = 365

daily = pl.read_csv(HERE / "processed" / "daily.csv")
res = seasonal_decompose(daily["demand"].to_numpy().astype(float), model="additive", period=PERIOD)

# 31-day centred moving average, wrapping around the year
SMOOTH = 31
one_year = res.seasonal[:PERIOD]
padded = np.concatenate([one_year[-(SMOOTH // 2):], one_year, one_year[: SMOOTH // 2]])
smooth = np.convolve(padded, np.ones(SMOOTH) / SMOOTH, mode="valid")

out = pl.DataFrame(
    {
        "day": daily["day"],
        "observed": res.observed,
        "trend": res.trend,
        "seasonal": res.seasonal,
        "seasonal_smooth": np.tile(smooth, 2),
        "resid": res.resid,
    }
).with_columns(pl.exclude("day", "observed").fill_nan(None).round(3))

out.write_csv(HERE / "processed" / "decomposition.csv")

trend = out["trend"].drop_nulls()
print(f"wrote decomposition.csv: {out.height} days")
print(f"trend:    {trend.min():.2f}–{trend.max():.2f} drums/day (days {out.filter(pl.col('trend').is_not_null())['day'][[0, -1]].to_list()})")
print(f"seasonal (smoothed): {smooth.min():.2f} to {smooth.max():.2f} "
      f"(low on day {smooth.argmin() + 1}, peak on day {smooth.argmax() + 1} of the year)")
print(f"resid sd: {out['resid'].drop_nulls().std():.2f} (near 0 by construction, see docstring)")
