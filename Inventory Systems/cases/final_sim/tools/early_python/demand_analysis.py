import sys, numpy as np, openpyxl
from scipy import stats
sys.stdout.reconfigure(encoding='utf-8')
ws = openpyxl.load_workbook(sys.argv[1], data_only=True).worksheets[0]
rows = list(ws.iter_rows(values_only=True))[1:]
t = np.array([r[0] for r in rows], float); D = np.array([r[1] or 0 for r in rows], float)
n = len(D); P = 365
print(f'days {n}, mean {D.mean():.2f}, sd {D.std(ddof=1):.2f}, min {D.min():.0f}, max {D.max():.0f}')

def design(tt, K, trend):
    cols = [np.ones_like(tt)] + ([tt] if trend else [])
    for k in range(1, K + 1):
        cols += [np.sin(2*np.pi*k*tt/P), np.cos(2*np.pi*k*tt/P)]
    return np.column_stack(cols)

def ols(X, y):
    b, *_ = np.linalg.lstsq(X, y, rcond=None); r = y - X @ b
    s2 = r @ r / (len(y) - X.shape[1]); se = np.sqrt(np.diag(s2 * np.linalg.inv(X.T @ X)))
    return b, se, r, 1 - (r @ r) / ((y - y.mean()) @ (y - y.mean()))

print('\n== 1. Trend (controlling for seasonality: 3 yearly harmonics + linear trend)')
X = design(t, 3, True); b, se, r, R2 = ols(X, D)
tt = b[1] / se[1]; p = 2 * stats.t.sf(abs(tt), n - X.shape[1])
print(f'slope {b[1]:+.5f} drums/day per day (se {se[1]:.5f}, t {tt:.2f}, p {p:.3f}) -> change over 730 days {b[1]*730:+.2f} drums/day ({b[1]*730/D.mean()*100:+.1f}% of mean)')
y1, y2 = D[:365], D[365:730]
d = y2 - y1; tp = stats.ttest_1samp(d, 0)
print(f'year 1 mean {y1.mean():.2f}, year 2 mean {y2.mean():.2f}; paired same-day difference {d.mean():+.2f} (t {tp.statistic:.2f}, p {tp.pvalue:.3f})')

print('\n== 2. Seasonality')
for K in (1, 2, 3, 4, 6):
    Xk = design(t, K, False); _, _, rk, R2k = ols(Xk, D)
    print(f'  {K} harmonic(s): R² {R2k:.3f}, residual sd {rk.std(ddof=Xk.shape[1]):.2f}')
X0 = design(t, 0, False); _, _, r0, _ = ols(X0, D); X2 = design(t, 2, False); _, _, r2, R22 = ols(X2, D)
F = ((r0 @ r0 - r2 @ r2) / 4) / (r2 @ r2 / (n - 5)); print(f'  F-test seasonality (2 harmonics vs flat): F {F:.0f}, p {stats.f.sf(F, 4, n-5):.1e}')
m1 = [y1[i*30:(i+1)*30].mean() for i in range(12)]; m2 = [y2[i*30:(i+1)*30].mean() for i in range(12)]
print(f'  30-day block correlation, year 1 vs year 2: r = {np.corrcoef(m1, m2)[0,1]:.3f}')
b2, _, _, _ = ols(X2, D); fit = X2 @ b2
print(f'  fitted seasonal low {fit.min():.1f}, high {fit.max():.1f} drums/day; peak on day-of-year {int(t[np.argmax(fit[:365])])}')

print('\n== 3. Day-of-week pattern')
res = D - fit; g = [res[t.astype(int) % 7 == k] for k in range(7)]
Fw = stats.f_oneway(*g); print(f'  ANOVA across 7 weekdays on deseasonalised demand: F {Fw.statistic:.2f}, p {Fw.pvalue:.3f}; weekday means {[round(x.mean(),1) for x in g]}')
ac = [np.corrcoef(res[:-L], res[L:])[0,1] for L in (1, 2, 7, 14)]
print(f'  autocorrelation of residuals, lags 1,2,7,14: {[round(a,3) for a in ac]}')

print('\n== 4. Randomness: is daily noise consistent with random orders of 3–12 drums?')
ES, ES2 = 7.5, ((12-3+1)**2 - 1)/12 + 7.5**2
print(f'  expected variance/mean for compound Poisson (sizes 3–12): {ES2/ES:.1f}; observed residual variance/mean: {res.var(ddof=5)/D.mean():.1f}')
for lo, hi in ((0, 15), (15, 35), (35, 60), (60, 200)):
    m = (fit >= lo) & (fit < hi)
    if m.sum() > 20: print(f'   when expected demand {lo}-{hi}: residual var/mean {res[m].var()/fit[m].mean():.1f} (n {m.sum()})')

print('\n== 5. Forecast accuracy: forecast one year from the other (both directions), daily and over 15-day review periods')
def same_day(train, w):
    out = np.empty(P)
    for i in range(P):
        idx = [(i + j) % P for j in range(-w, w + 1)]
        out[i] = train[idx].mean()
    return out
def harm(train, K):
    tt = np.arange(1, P + 1, dtype=float); Xh = design(tt, K, False); bh, *_ = np.linalg.lstsq(Xh, train, rcond=None); return Xh @ bh
methods = {'level (one average for the whole year)': lambda tr: np.full(P, tr.mean())}
for w in (0, 1, 3, 7, 10, 14, 21, 30, 45):
    methods[f'same day ±{w}'] = (lambda w: lambda tr: same_day(tr, w))(w)
for K in (1, 2, 3):
    methods[f'{K} harmonic(s) (smooth seasonal curve)'] = (lambda K: lambda tr: harm(tr, K))(K)
def blocks(x, L): return np.array([x[i:i+L].sum() for i in range(0, P - L + 1, L)])
print(f'  {"method":40s} {"MAE/day":>8s} {"RMSE/day":>9s} {"MAE 15-day":>11s} {"bias/day":>9s}')
rowsout = []
for name, f in methods.items():
    e = []; e15 = []; bias = []
    for tr, te in ((y1, y2), (y2, y1)):
        fc = f(tr); e.append(te - fc); e15.append(blocks(te, 15) - blocks(fc, 15)); bias.append((te - fc).mean())
    e = np.concatenate(e); e15 = np.concatenate(e15)
    rowsout.append((name, np.abs(e).mean(), np.sqrt((e**2).mean()), np.abs(e15).mean(), np.mean(bias)))
for r in rowsout: print(f'  {r[0]:40s} {r[1]:8.2f} {r[2]:9.2f} {r[3]:11.1f} {r[4]:+9.2f}')
# noise floor: error if we knew the true smooth curve (approx: 2-harmonic fit on both years)
fb = (X2 @ b2); print(f'  noise floor (true seasonal curve, fitted on both years): MAE/day {np.abs(D-fb).mean():.2f}, MAE 15-day {np.abs(np.concatenate([blocks(D[:365]-fb[:365],15),blocks(D[365:730]-fb[365:730],15)])).mean():.1f}')
