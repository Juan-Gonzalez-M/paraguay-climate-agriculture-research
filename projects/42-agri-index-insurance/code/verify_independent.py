#!/usr/bin/env python3
"""Independent standard-library reconstruction of the contracts and their metrics.

Usage: python3 code/verify_independent.py [--root REPO_ROOT]

Re-derives, from data/derived only and without R, the input hashes, the
support rule, the standardization, the trigger quantiles, the yield trends,
the budget calibration, the bad-season classification, every payout and
loss in results/tables/evaluation_panel.csv, and every value of
metrics_summary.csv and sensitivity_excl_2021_22.csv. Sample sizes are read from
results/tables/row_accounting.csv and cross-checked, not hard-coded.
"""
import argparse, csv, hashlib, math, statistics, sys
from collections import defaultdict
from pathlib import Path

ap = argparse.ArgumentParser()
ap.add_argument("--root", default=str(Path(__file__).resolve().parent.parent))
root = Path(ap.parse_args().root).resolve()
out = root / "results" / "tables"
TOL = 1e-7

def rows(p):
    with open(p, newline="", encoding="utf-8") as f: return list(csv.DictReader(f))
def num(x): return float(x) if x not in ("", "NA", None) else math.nan
def sha(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""): h.update(b)
    return h.hexdigest()
def close(a, b, why):
    if not math.isclose(a, b, rel_tol=TOL, abs_tol=TOL): raise AssertionError(f"{why}: {a} != {b}")
def quantile7(v, p):
    v = sorted(v); z = (len(v) - 1) * p; i = int(math.floor(z))
    return v[i] if i + 1 >= len(v) else v[i] + (z - i) * (v[i + 1] - v[i])
def key(r): return (r["geo_id"], int(r["season_start"]))

# Inputs: hashes against both the run manifest and data/MANIFEST.csv.
manifest = {r["input"]: r for r in rows(root / "data" / "MANIFEST.csv")}
src = {}
for r in rows(out / "input_manifest.csv"):
    p = root / r["file"]
    assert not Path(r["file"]).is_absolute(), "absolute path in input_manifest.csv"
    assert sha(p) == r["sha256"] == manifest[r["role"]]["sha256"], r["role"]
    src[r["role"]] = p
assert set(src) == {"mag", "chirps", "modis", "calendar"}

cal = [r for r in rows(src["calendar"]) if r["cultivo"] == "soja" and r["temporada"] == "zafra" and r["etapa"] == "cosecha"]
assert any(int(r["mes_inicio"]) <= 12 and int(r["mes_fin"]) >= 2 for r in cal), "calendar does not support Dec-Feb"
vc = rows(out / "calendar_validation.csv")
assert len(vc) == 2 and vc[0]["window"] == "rain_dec_feb" and vc[0]["status"] == "month_overlap_with_harvest_dec_mar_not_contained"

# MAG with strict key identity and complete climate windows.
# Public workbook name and sheet; provenance may carry a local folder before it.
book = "1 - SERIEHISTORICA_16_principales.xlsx#SOJA!"
def in_book(s): return s.startswith(book) or ("/" + book) in s
mag = defaultdict(list)
for r in rows(src["mag"]):
    if r["nivel_geo"] == "departamento" and r["variable"] in {"soja_rendimiento", "soja_superficie"} and in_book(r["archivo_origen"]):
        mag[(r["id_geo"], int(r["fecha"][:4]), r["variable"])].append(num(r["valor"]))
mag1 = {}
for k, v in mag.items():
    assert len(v) == 1, k
    mag1[k] = v[0]
def climate(path, var, months0, months1, fn):
    # Incomplete windows are kept as NaN so that the panel guard below can
    # tell them apart from windows that do not exist at all.
    g = defaultdict(list); seen = set()
    for r in rows(path):
        if r["nivel_geo"] != "departamento" or r["variable"] != var: continue
        y, m = int(r["fecha"][:4]), int(r["fecha"][5:7])
        c = y if m in months0 else y - 1 if m in months1 else None
        if c is None: continue
        # Guard: three DISTINCT months per window (a duplicate must not stand in for a missing month).
        if (r["id_geo"], y, m) in seen: raise SystemExit(f"FAIL: duplicated month in the {var} window input: {r['id_geo']} {y}-{m:02d}")
        seen.add((r["id_geo"], y, m))
        g[(r["id_geo"], c)].append(num(r["valor"]))
    need = len(months0) + len(months1)
    return {k: fn(v) if len(v) == need and all(math.isfinite(x) for x in v) else math.nan for k, v in g.items()}
rain = climate(src["chirps"], "precipitacion", {12}, {1, 2}, sum)
ndvi = climate(src["modis"], "modis_ndvi", {11, 12}, {1}, statistics.mean)
d = []
for geo, c, var in mag1:
    if var != "soja_rendimiento": continue
    k = (geo, c)
    y, s = mag1[k + ("soja_rendimiento",)], mag1.get(k + ("soja_superficie",), math.nan)
    # Guard: a contract-period department-season with valid yield and area whose
    # climate window exists but is incomplete or non-finite stops the check
    # (it must not be counted, nor silently dropped, by the support rule).
    if 2007 <= c <= 2024 and math.isfinite(y) and math.isfinite(s) and y > 0 and s > 0 and k in rain and k in ndvi \
            and not (math.isfinite(rain[k]) and math.isfinite(ndvi[k])):
        raise SystemExit(f"FAIL: incomplete or non-finite climate window entering the support rule: {geo} {c}")
    # Coverage guard: a contract-period department-season with valid yield and
    # area must have both climate windows; an absent window must stop the
    # check, not shrink the panel silently.
    if 2007 <= c <= 2024 and math.isfinite(y) and math.isfinite(s) and y > 0 and s > 0 and not (k in rain and k in ndvi):
        raise SystemExit(f"FAIL: climate window absent for a contract-period department-season with valid yield and area: {geo} {c}")
    if 2007 <= c <= 2024 and all(math.isfinite(x) for x in (y, s, rain.get(k, math.nan), ndvi.get(k, math.nan))) and y > 0 and s > 0:
        d.append(dict(geo_id=geo, season_start=c, yield_=y, area=s, rain=rain[k], ndvi=ndvi[k]))
counts = defaultdict(int)
for r in d:
    if r["season_start"] <= 2015: counts[r["geo_id"]] += 1
support = {g for g, n in counts.items() if n == 9}
support_file = {r["geo_id"]: r for r in rows(out / "department_support.csv")}
assert set(support_file) == {r["geo_id"] for r in d}
for g, r in support_file.items():
    assert (r["included"] == "TRUE") == (g in support)
    assert int(r["n_valid_train"]) == counts[g]
    assert r["reason"] == ("nine_training_seasons" if g in support else "incomplete_training_history")
d = [r for r in d if r["geo_id"] in support]
tr = [r for r in d if r["season_start"] <= 2015]; ev = [r for r in d if r["season_start"] >= 2016]
acc = {r["step"]: int(r["n"]) for r in rows(out / "row_accounting.csv")}
assert acc["train"] == len(tr) == 9 * len(support), "training size"
assert acc["eval"] == len(ev) and acc["panel_with_climate"] == len(d), "evaluation/panel size"
assert acc["mag_soy_department_selected_book"] == sum(len(v) for v in mag.values())
assert acc["mag_rows_full_source"] == int(manifest["mag"]["source_rows"])

for fld in ("rain", "ndvi"):
    by = defaultdict(list)
    for r in tr: by[r["geo_id"]].append(r[fld])
    for r in d: r[fld + "_z"] = (r[fld] - statistics.mean(by[r["geo_id"]])) / statistics.stdev(by[r["geo_id"]])
qrain = quantile7([r["rain_z"] for r in tr], 1 / 3); qndvi = quantile7([r["ndvi_z"] for r in tr], 1 / 3)
params = {r["parameter"]: num(r["value"]) for r in rows(out / "contract_parameters.csv")}
close(qrain, params["rain_threshold_z"], "q rain"); close(qndvi, params["ndvi_threshold_z"], "q ndvi")

trend = {}
for g in support:
    z = [r for r in tr if r["geo_id"] == g]; mx = statistics.mean(r["season_start"] for r in z); my = statistics.mean(r["yield_"] for r in z)
    b = sum((r["season_start"] - mx) * (r["yield_"] - my) for r in z) / sum((r["season_start"] - mx) ** 2 for r in z); trend[g] = (my - b * mx, b)
for r in ev:
    a, b = trend[r["geo_id"]]; r["cf"] = a + b * r["season_start"]; r["loss"] = max(0, 100 * (1 - r["yield_"] / r["cf"]))
for r in rows(out / "yield_trends.csv"):
    a, b = trend[r["geo_id"]]; close(a, num(r["intercept"]), "intercept"); close(b, num(r["annual_slope"]), "slope")

def raw(r, k):
    a = 30 * int(r["rain_z"] <= qrain); b = 30 * int(r["ndvi_z"] <= qndvi)
    return a if k == "rain_dec_feb" else b if k == "ndvi_nov_jan" else (a + b) / 2
contracts = ["rain_dec_feb", "ndvi_nov_jan", "combined_15_15"]
calib = {r["contract"]: r for r in rows(out / "contract_calibration.csv")}
for k in contracts:
    scale = 10 / statistics.mean(raw(r, k) for r in tr); close(scale, num(calib[k]["budget_scale"]), "scale " + k)
    close(statistics.mean(raw(r, k) * scale for r in tr), num(calib[k]["target_mean_payout"]), "budget " + k)
    for r in ev: r["pay_" + k] = raw(r, k) * scale

bad = {}
for c in sorted({r["season_start"] for r in ev}):
    z = [r for r in ev if r["season_start"] == c]; bad[c] = sum(r["loss"] * r["area"] for r in z) / sum(r["area"] for r in z) >= 10
seasons = rows(out / "season_classification.csv")
assert len(seasons) == len(bad)
for r in seasons:
    assert (r["is_bad"] == "TRUE") == bad[int(r["season_start"])]
assert acc["bad_seasons"] == sum(bad.values())

panel = rows(out / "evaluation_panel.csv")
assert len(panel) == len(ev) * 4
lookup = {(r["geo_id"], r["season_start"]): r for r in ev}
for r in panel:
    e = lookup[key(r)]; close(num(r["loss_pct"]), e["loss"], "loss panel")
    pay = 0 if r["contract"] == "no_cover" else e["pay_" + r["contract"]]
    close(num(r["payout_pct"]), pay, "payout panel")
    close(num(r["uncovered_loss_pct"]), max(e["loss"] - pay, 0), "uncovered")
    assert (r["bad_season"] == "TRUE") == bad[int(r["season_start"])]

# Headline metrics, recomputed from this script's own payouts and losses
# (not from evaluation_panel.csv), for both summary tables.
def metric_values(z, k):
    pay = [0.0 if k == "no_cover" else r["pay_" + k] for r in z]
    L = [r["loss"] for r in z]; U = [max(l - p, 0) for l, p in zip(L, pay)]
    tail = [l >= 20 for l in L]; nl = [p for p, l in zip(pay, L) if l == 0]
    m = lambda v: sum(v) / len(v)
    return {
        "n_dept_season": len(z), "n_seasons": len({r["season_start"] for r in z}),
        "mean_loss_pct": m(L), "mean_payout_pct": m(pay), "mean_uncovered_loss_pct": m(U),
        "reduction_E_L2_pct": 100 * (1 - m([u * u for u in U]) / m([l * l for l in L])),
        "rmse_payout_minus_loss_pct": math.sqrt(m([(p - l) ** 2 for p, l in zip(pay, L)])),
        "mean_payout_no_loss_pct": m(nl) if nl else math.nan, "total_payout_no_loss": sum(nl),
        "tail_loss_total": sum(l for l, t in zip(L, tail) if t),
        "tail_uncovered_loss_total": sum(u for u, t in zip(U, tail) if t),
        "tail_uncovered_share_pct": 100 * sum(u for u, t in zip(U, tail) if t) / sum(l for l, t in zip(L, tail) if t) if any(tail) else math.nan,
    }
n_metrics = 0
for fname, sample, names in (("metrics_summary.csv", ev, ("all", "bad")),
                             ("sensitivity_excl_2021_22.csv", [r for r in ev if r["season_start"] != 2021], ("all_excl_2021_22", "bad_excl_2021_22"))):
    universes = {names[0]: sample, names[1]: [r for r in sample if bad[r["season_start"]]]}
    table = rows(out / fname)
    assert len(table) == len(universes) * (len(contracts) + 1), fname
    for r in table:
        mine = metric_values(universes[r["universe"]], r["contract"])
        for col, v in mine.items():
            close(num(r[col]), v, f"{fname} {r['universe']} {r['contract']} {col}"); n_metrics += 1

print(f"PASS: {len(support)} departments, {len(tr)} training, {len(ev)} evaluation; hashes, support, parameters, trends, payouts, panel and {n_metrics} summary metrics reconciled.")
