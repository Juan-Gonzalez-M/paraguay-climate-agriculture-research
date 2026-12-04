#!/usr/bin/env python3
"""Computational re-implementation of the 10R v4 expanding-window validation.

Written from docs/es/ESPECIFICACION_10R*.md, without reading the R code. It rebuilds
the panel, re-estimates OLS and checks the aggregate v4 metrics (RMSE, production
errors, wins, sign test). It does not check individual predictions, the
Driscoll-Kraay inference or the implied loss.
Usage: python3 -I verify_independent.py <derived dir> <v4 output dir>
Stdlib + numpy. Writes nothing to disk; prints a summary and one line per check.
"""
import csv
import math
import os
import sys
from collections import defaultdict

try:
    import numpy as np
except ModuleNotFoundError:
    raise SystemExit("numpy not found by this interpreter. `python3 -I` ignores the user "
                     "site-packages: install numpy in a virtual environment (see README, Reproduce).")

TOL = 1e-8
FIRST_TARGET, LAST_TARGET = 2014, 2024
MIN_TRAIN = 3
NDVI_REF = (2000, 2019)  # campaigns c (January c+1 in 2001..2020); see notes
MODELS = {
    "base": [],
    "v1": ["Dv1", "Wv1", "K1"],
    "v3": ["D", "W", "K"],
    "ndvi": ["Dn", "Wn"],
}


def fnum(s):
    if s in ("NA", "", "NaN"):
        return None
    return float(s)


def read_long(path):
    out = {}
    with open(path, newline="", encoding="utf-8") as fh:
        for r in csv.DictReader(fh):
            if r["nivel_geo"] != "departamento":
                raise SystemExit(f"unexpected nivel_geo in {path}: {r['nivel_geo']}")
            y, m = int(r["fecha"][:4]), int(r["fecha"][5:7])
            key = (r["id_geo"], r["variable"], y, m)
            v = fnum(r["valor"])
            if key in out:
                if out[key] != v:
                    raise SystemExit(f"conflicting duplicate {key} in {path}")
                continue
            out[key] = v
    return out


def build_panel(ddir):
    mag = read_long(os.path.join(ddir, "mag_soy_department.csv"))
    spei = read_long(os.path.join(ddir, "spei3_department.csv"))
    era = read_long(os.path.join(ddir, "era5land_department.csv"))
    ndvi = read_long(os.path.join(ddir, "modis_ndvi_department.csv"))

    def g(tab, d, var, y, m):
        return tab.get((d, var, y, m))

    # NDVI Nov(c)-Jan(c+1) mean and per-department reference stats
    def ndvi_win(d, c):
        vals = [g(ndvi, d, "modis_ndvi", c, 11), g(ndvi, d, "modis_ndvi", c, 12),
                g(ndvi, d, "modis_ndvi", c + 1, 1)]
        return None if any(v is None for v in vals) else sum(vals) / 3.0

    ndvi_ref = {}
    for d in sorted({k[0] for k in ndvi}):
        xs = [ndvi_win(d, c) for c in range(NDVI_REF[0], NDVI_REF[1] + 1)]
        xs = [x for x in xs if x is not None]
        if len(xs) >= 2:
            ndvi_ref[d] = (float(np.mean(xs)), float(np.std(xs, ddof=1)), len(xs))

    keys = sorted({(k[0], k[2]) for k in mag})
    panel, acct = [], defaultdict(int)
    for d, c in keys:
        sup = mag.get((d, "soja_superficie", c, 7))
        ren = mag.get((d, "soja_rendimiento", c, 7))
        if not (sup is not None and sup > 0):
            acct["sup_no_positiva"] += 1
            continue
        if not (ren is not None and ren > 0):
            acct["sup_pos_rend_no_pos"] += 1
            continue
        s_feb = g(spei, d, "spei_3", c + 1, 2)
        s_jan = g(spei, d, "spei_3", c + 1, 1)
        hk = [g(era, d, "dias_tmax_ge_35C", yy, mm) for yy, mm in
              ((c, 11), (c, 12), (c + 1, 1), (c + 1, 2))]
        nw = ndvi_win(d, c)
        if None in (s_feb, s_jan, nw) or None in hk or d not in ndvi_ref:
            acct["covariable_faltante"] += 1
            continue
        mu, sd, _ = ndvi_ref[d]
        z = (nw - mu) / sd
        panel.append(dict(
            id_geo=d, c=c, sup=sup, rend=ren, y=100.0 * math.log(ren),
            Dv1=min(s_feb, 0.0), Wv1=max(s_feb, 0.0), K1=hk[1] + hk[2] + hk[3],
            D=min(s_jan, 0.0), W=max(s_jan, 0.0), K=hk[0] + hk[1] + hk[2],
            Dn=min(z, 0.0), Wn=max(z, 0.0)))
        acct["muestra"] += 1
    # soil moisture would not change the sample (S1 of v3)
    sm_missing = 0
    for r in panel:
        for var in ("humedad_suelo_7_28cm", "humedad_suelo_28_100cm"):
            for yy, mm in ((r["c"], 11), (r["c"], 12), (r["c"] + 1, 1)):
                if g(era, r["id_geo"], var, yy, mm) is None:
                    sm_missing += 1
    acct["obs_muestra_sin_humedad_suelo"] = sm_missing
    return panel, dict(acct)


def design(rows, covs, deps):
    idx = {d: i for i, d in enumerate(deps)}
    nd = len(deps)
    X = np.zeros((len(rows), 2 * nd + len(covs)))
    for i, r in enumerate(rows):
        j = idx[r["id_geo"]]
        X[i, j] = 1.0
        X[i, nd + j] = r["c"] - 2015.0  # centring: predictions invariant (dept FE)
        for k, v in enumerate(covs):
            X[i, 2 * nd + k] = r[v]
    return X


def expanding(panel):
    preds = []  # (model, c, id_geo, y, yhat, sup, rend)
    for c in range(FIRST_TARGET, LAST_TARGET + 1):
        train_all = [r for r in panel if r["c"] < c]
        cnt = defaultdict(int)
        for r in train_all:
            cnt[r["id_geo"]] += 1
        deps = sorted(d for d, n in cnt.items() if n >= MIN_TRAIN)
        train = [r for r in train_all if r["id_geo"] in deps]
        test = [r for r in panel if r["c"] == c and r["id_geo"] in deps]
        yv = np.array([r["y"] for r in train])
        for m, covs in MODELS.items():
            X = design(train, covs, deps)
            if np.linalg.matrix_rank(X) != X.shape[1]:
                raise SystemExit(f"rank deficient design: {m} target {c}")
            b, *_ = np.linalg.lstsq(X, yv, rcond=None)
            yh = design(test, covs, deps) @ b
            for r, h in zip(test, yh):
                preds.append((m, c, r["id_geo"], r["y"], float(h), r["sup"], r["rend"]))
    return preds


def metrics(preds):
    res = {}
    for m in MODELS:
        p = [x for x in preds if x[0] == m]
        e = np.array([x[3] - x[4] for x in p])
        out = dict(n=len(p), rmse_total=float(np.sqrt(np.mean(e ** 2))), by={})
        for c in range(FIRST_TARGET, LAST_TARGET + 1):
            q = [x for x in p if x[1] == c]
            ec = np.array([x[3] - x[4] for x in q])
            obs = sum(x[5] * x[6] for x in q)
            prd = sum(x[5] * math.exp(x[4] / 100.0) for x in q)
            out["by"][c] = dict(n=len(q), rmse=float(np.sqrt(np.mean(ec ** 2))),
                                err_prod_pct=100.0 * (prd - obs) / obs)
        obs = sum(x[5] * x[6] for x in p)
        prd = sum(x[5] * math.exp(x[4] / 100.0) for x in p)
        out["err_prod_pct_total"] = 100.0 * (prd - obs) / obs
        res[m] = out
    return res


def binom_two_sided(x, n, p=0.5):
    """R's binom.test two-sided p-value (relErr = 1 + 1e-7)."""
    d = [math.comb(n, k) * p ** k * (1 - p) ** (n - k) for k in range(n + 1)]
    rel = 1 + 1e-7
    return min(1.0, sum(v for v in d if v <= d[x] * rel))


def comparison(res):
    out = {}
    base = res["base"]
    for m in MODELS:
        if m == "base":
            out[m] = dict(rmse_total=base["rmse_total"], gana=None, p_signos=None,
                          mejora=None, robusta=None)
            continue
        gana = sum(res[m]["by"][c]["rmse"] < base["by"][c]["rmse"] for c in base["by"])
        mej = res[m]["rmse_total"] < base["rmse_total"]
        out[m] = dict(rmse_total=res[m]["rmse_total"], gana=gana,
                      p_signos=binom_two_sided(gana, len(base["by"])),
                      mejora=mej, robusta=bool(mej and gana >= 9))
    return out


def summary(panel, acct, res, comp):
    print("== Panel construido (resumen)")
    print(f"   contabilidad: {acct}")
    deps = sorted({r['id_geo'] for r in panel})
    cs = sorted({r['c'] for r in panel})
    print(f"   obs={len(panel)} departamentos={len(deps)} campañas={len(cs)} ({cs[0]}..{cs[-1]})")
    print(f"   departamentos: {' '.join(deps)}")
    for v in ("y", "Dv1", "Wv1", "K1", "D", "W", "K", "Dn", "Wn"):
        a = np.array([r[v] for r in panel])
        print(f"   {v:4s} media={a.mean():12.6f} sd={a.std(ddof=1):12.6f} "
              f"min={a.min():12.6f} max={a.max():12.6f}")
    print("== RMSE expansivo (100 x log rend.)")
    print("   campaña   n " + " ".join(f"{m:>9s}" for m in MODELS))
    for c in range(FIRST_TARGET, LAST_TARGET + 1):
        print(f"   {c}/{(c + 1) % 100:02d} {res['base']['by'][c]['n']:3d} "
              + " ".join(f"{res[m]['by'][c]['rmse']:9.4f}" for m in MODELS))
    print(f"   total   {res['base']['n']:3d} "
          + " ".join(f"{res[m]['rmse_total']:9.4f}" for m in MODELS))
    print("== Comparación con base")
    for m, d in comp.items():
        print(f"   {m:5s} rmse={d['rmse_total']:.4f} gana={d['gana']} "
              f"p={d['p_signos']} mejora={d['mejora']} robusta={d['robusta']}")


def read_csv(path):
    with open(path, newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


class Checker:
    def __init__(self):
        self.n = self.fail = 0
        self.maxdiff = 0.0

    def num(self, label, ref, mine):
        self.n += 1
        try:
            r = float(ref)
        except ValueError:
            r = float("nan")
        d = abs(r - mine)
        ok = d <= TOL
        if ok:
            self.maxdiff = max(self.maxdiff, d)
        self.fail += not ok
        print(f"{'OK  ' if ok else 'FAIL'} {label}: R={ref} py={mine!r} |d|={d:.3e}")

    def exact(self, label, ref, mine):
        self.n += 1
        ok = ref == mine
        self.fail += not ok
        print(f"{'OK  ' if ok else 'FAIL'} {label}: R={ref} py={mine}")


def compare(outdir, res, comp):
    ck = Checker()
    seasons = [str(c) for c in range(FIRST_TARGET, LAST_TARGET + 1)]
    val = read_csv(os.path.join(outdir, "validacion_expansiva.csv"))
    ck.exact("validacion_expansiva filas c", [r["c"] for r in val], ["total"] + seasons)
    for r in val:
        c = r["c"]
        if c == "total":
            n = res["base"]["n"]
            vals = {m: (res[m]["rmse_total"], res[m]["err_prod_pct_total"]) for m in MODELS}
        else:
            n = res["base"]["by"][int(c)]["n"]
            vals = {m: (res[m]["by"][int(c)]["rmse"], res[m]["by"][int(c)]["err_prod_pct"])
                    for m in MODELS}
        for m in MODELS:  # n must agree across models (same predicted set)
            nm = res[m]["n"] if c == "total" else res[m]["by"][int(c)]["n"]
            if nm != n:
                raise SystemExit(f"consistency check: n differs across models at {c}")
        ck.exact(f"validacion[{c}].n", r["n"], str(n))
        for m in MODELS:
            ck.num(f"validacion[{c}].rmse_{m}", r[f"rmse_{m}"], vals[m][0])
            ck.num(f"validacion[{c}].err_prod_pct_{m}", r[f"err_prod_pct_{m}"], vals[m][1])
    cmp_rows = read_csv(os.path.join(outdir, "comparacion_base.csv"))
    ck.exact("comparacion_base modelos", [r["modelo"] for r in cmp_rows],
             [m for m in MODELS if m != "base"])
    lg = {True: "TRUE", False: "FALSE"}
    for r in cmp_rows:
        m = r["modelo"]
        d = comp[m]
        ck.num(f"comparacion[{m}].rmse_total", r["rmse_total"], d["rmse_total"])
        ck.num(f"comparacion[{m}].rmse_base", r["rmse_base"], res["base"]["rmse_total"])
        ck.exact(f"comparacion[{m}].campanias", r["campanias"], str(len(seasons)))
        ck.exact(f"comparacion[{m}].gana", r["gana"], str(d["gana"]))
        ck.num(f"comparacion[{m}].p_signos", r["p_signos"], d["p_signos"])
        ck.exact(f"comparacion[{m}].mejora", r["mejora"], lg[d["mejora"]])
        ck.exact(f"comparacion[{m}].robusta", r["robusta"], lg[d["robusta"]])
    print(f"checks={ck.n} fallos={ck.fail} max|d| (checks OK)={ck.maxdiff:.3e} tol={TOL:g}")
    return ck.fail == 0


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    panel, acct = build_panel(sys.argv[1])
    preds = expanding(panel)
    res = metrics(preds)
    comp = comparison(res)
    summary(panel, acct, res, comp)
    print("== Checks contra", sys.argv[2])
    ok = compare(sys.argv[2], res, comp)
    print("VERIFY PASS" if ok else "VERIFY FAIL")
    sys.exit(0 if ok else 1)
