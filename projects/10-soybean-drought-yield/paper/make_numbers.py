#!/usr/bin/env python3
"""Write paper/numbers.tex (LaTeX macros) from the published results/ of project 10.

Usage: python3 paper/make_numbers.py [results_dir]
Every reported result in note.tex and slides.tex is a macro defined here. The script reads only
results/v3, results/v4 and results/sensibilidad (never results/_runs) and fails if a looked-up row is
missing or not unique, or if a statement that the text makes in words no longer holds.
"""
import math
import sys
from pathlib import Path

import pandas as pd

here = Path(__file__).resolve().parent
R = Path(sys.argv[1]) if len(sys.argv) > 1 else here.parent / "results"
out = []


def read(name):
    df = pd.read_csv(R / name, keep_default_na=False)
    for col in df.columns:  # logical columns as the strings written by R
        if df[col].dtype == bool:
            df[col] = df[col].map({True: "TRUE", False: "FALSE"})
    return df


def one(df, **kw):
    x = df
    for k, v in kw.items():
        x = x[x[k].astype(str) == str(v)]
    if len(x) != 1:
        raise SystemExit(f"expected one row for {kw}, got {len(x)}")
    return x.iloc[0]


def num(x, d=1):
    s = f"{float(x):,.{d}f}"
    if s.startswith("-") and float(s[1:].replace(",", "")) == 0:  # no negative zero
        s = s[1:]
    if s.startswith("-"):
        s = "\\ensuremath{-}" + s[1:]
    return s.replace(",", "{,}")


def mac(name, value):
    if not name.isalpha():
        raise SystemExit(f"bad macro name {name}")
    out.append(f"\\newcommand{{\\{name}}}{{{value}}}")


def coef(prefix, r, d=1, t17=False):
    """Coefficient and approximate 95% Driscoll-Kraay interval; optionally the t(G-1) interval."""
    mac(prefix, num(r.coef, d))
    mac(prefix + "lo", num(r.ic95_inf, d))
    mac(prefix + "hi", num(r.ic95_sup, d))
    if t17:
        mac(prefix + "tlo", num(r.ic95_inf_t, d))
        mac(prefix + "thi", num(r.ic95_sup_t, d))


def season(c):
    c = int(c)
    return f"{c}/{str(c + 1)[-2:]}"


WORD = {7: "seven", 8: "eight", 2: "two", 3: "three", 11: "eleven", 17: "17", 18: "18"}

# ---------------------------------------------------------------- sample
mu = read("v3/muestra.csv")
co = read("v3/contabilidad.csv")
pan = read("v3/panel_estimacion.csv")
n = int(one(mu).n)
mac("NObs", n)
mac("NDept", pan.id_geo.nunique())
mac("NSeason", pan.c.nunique())
mac("FirstSeason", season(pan.c.min()))
mac("LastSeason", season(pan.c.max()))
mac("NDupCollapsed", int(one(co, paso="duplicados_identicos_colapsados").n))
if len(pan) != n:
    raise SystemExit("panel_estimacion and muestra disagree")

# ---------------------------------------------------------------- headline coefficients (v3 run)
cf = read("v3/coeficientes.csv")
coef("BDvOne", one(cf, especificacion="S3_ventana_v1_dic_feb", termino="Dv1"))
coef("BKvOne", one(cf, especificacion="S3_ventana_v1_dic_feb", termino="K1"), 2)
coef("BDvThree", one(cf, especificacion="principal_nov_ene", termino="D"))
coef("BKvThree", one(cf, especificacion="principal_nov_ene", termino="K"), 2)
coef("BDvThreeNoTwentyOne", one(cf, especificacion="R4_sin_2021_22", termino="D"))
mac("NObsNoTO", int(one(cf, especificacion="R4_sin_2021_22", termino="D").n))
coef("BKvThreeNoTwentyOne", one(cf, especificacion="R4_sin_2021_22", termino="K"), 2)
coef("BDsoil", one(cf, especificacion="S1_humedad_suelo", termino="Ds"))
coef("BKsoil", one(cf, especificacion="S1_humedad_suelo", termino="K"), 2)
coef("BDndvi", one(cf, especificacion="NDVI_referencia", termino="Dn"))
mac("BDvOnePct", num(100 * (1 - math.exp(-float(one(cf, especificacion="S3_ventana_v1_dic_feb", termino="Dv1").coef) / 100)), 0))
heat = cf[cf.termino.isin(["K", "K1"])]
if not ((heat.coef.astype(float) < 0).all() and (heat.ic95_inf.astype(float) < 0).all()
        and (heat.ic95_sup.astype(float) > 0).all()):
    raise SystemExit("heat coefficients are no longer all negative with intervals that include zero")

# ---------------------------------------------------------------- season fixed effects, t17
fe = read("sensibilidad/efectos_fijos_campania.csv")
coef("BDvOnePooled", one(fe, modelo="v1_dic_feb", efectos_campania="no", termino="Dv1"), t17=True)
coef("BDvOneFE", one(fe, modelo="v1_dic_feb", efectos_campania="si", termino="Dv1"), t17=True)
mac("Gminusone", int(one(fe, modelo="v1_dic_feb", efectos_campania="no", termino="Dv1").gl_t))

# ---------------------------------------------------------------- season deletion
el = read("sensibilidad/eliminacion_campania.csv")
coef("BDnoTwentyOne", one(el, modelo="v1_dic_feb", efectos_campania="no", campanias_excluidas="2021/22", termino="Dv1"))
coef("BDnoEpisodes", one(el, modelo="v1_dic_feb", efectos_campania="no",
                         campanias_excluidas="2008/09+2011/12+2021/22", termino="Dv1"))
x = el[(el.modelo == "v1_dic_feb") & (el.efectos_campania == "si") & (el.termino == "Dv1")
       & (~el.campanias_excluidas.str.contains(r"\+"))]
excl = x[(x.ic95_inf.astype(float) > 0) | (x.ic95_sup.astype(float) < 0)]
if list(excl.campanias_excluidas) != ["2024/25"]:
    raise SystemExit(f"FE single-season deletions excluding zero changed: {list(excl.campanias_excluidas)}")
mac("FEdelExcl", excl.campanias_excluidas.iloc[0])
# Text: without season effects, 2023/24 is the only single-season deletion whose interval includes zero.
x = el[(el.modelo == "v1_dic_feb") & (el.efectos_campania == "no") & (el.termino == "Dv1")
       & (~el.campanias_excluidas.str.contains(r"\+"))]
incl = x[(x.ic95_inf.astype(float) <= 0) & (x.ic95_sup.astype(float) >= 0)]
if list(incl.campanias_excluidas) != ["2023/24"]:
    raise SystemExit(f"pooled single-season deletions including zero changed: {list(incl.campanias_excluidas)}")
if sorted(x.campanias_excluidas) != sorted(season(c) for c in pan.c.astype(int).unique()):
    raise SystemExit("pooled single-season deletions are not one per season of the panel")
mac("NSeasonDel", len(x))
mac("PooledDelIncl", incl.campanias_excluidas.iloc[0])
coef("BDnoTwentyThree", incl.iloc[0])

# ---------------------------------------------------------------- v1 record checks R1, R4
rb = read("sensibilidad/robustez_v1.csv")
coef("BDrOne", one(rb, chequeo="R1_pondera_superficie_previa", termino="Dv1"))
coef("BKrOne", one(rb, chequeo="R1_pondera_superficie_previa", termino="K1"), 2)

# ---------------------------------------------------------------- MAG common-factor transitions
ma = read("sensibilidad/mag_asignacion.csv")
y = ma[ma.variable == "soja_rendimiento"]
a = ma[ma.variable == "soja_superficie"]
mac("NTransitions", len(y))
mac("NMarkedYield", int((y.factor_comun == "TRUE").sum()))
mac("NMarkedYieldWord", WORD[int((y.factor_comun == "TRUE").sum())])
mac("NMarkedArea", int((a.factor_comun == "TRUE").sum()))
mac("NMarkedAreaWord", WORD[int((a.factor_comun == "TRUE").sum())])
mac("NExactYield", int((y.factor_comun_estricto == "TRUE").sum()))
mac("NExactYieldWord", WORD[int((y.factor_comun_estricto == "TRUE").sum())])
mac("NNearYield", int((y.casi_asignada == "TRUE").sum()))
mac("NNearYieldWord", WORD[int((y.casi_asignada == "TRUE").sum())])
my = y[y.factor_comun == "TRUE"]
mac("MarkedDeptMin", int(my.n_deptos.astype(int).min()))
mac("MarkedDeptMax", int(my.n_deptos.astype(int).max()))
mac("MarkedYieldList", "; ".join(f"{r.campania_desde}$\\to${r.campania_hasta}" for r in my.itertuples()))
for k, (d, h) in {"A": ("2010/11", "2011/12"), "B": ("2011/12", "2012/13")}.items():
    r = one(y, campania_desde=d, campania_hasta=h)
    if r.casi_asignada != "TRUE":
        raise SystemExit(f"{d}->{h} no longer nearly allocated")
    mac(f"Near{k}In", int(r.deptos_dentro_1pct))
    mac(f"Near{k}N", int(r.n_deptos))
    mac(f"Near{k}Disp", num(100 * float(r.dispersion_dentro_1pct), 3))
ra = one(a, campania_desde="2011/12", campania_hasta="2012/13")
if not (ra.factor_comun == "TRUE" and one(y, campania_desde="2011/12", campania_hasta="2012/13").factor_comun == "FALSE"):
    raise SystemExit("2011/12->2012/13 area-only mark changed")

re_ = read("sensibilidad/asignacion_mag_reestimacion.csv")
va = read("sensibilidad/asignacion_mag_variantes.csv")


def mag(prefix, df, modelo, exclusion, term, d=1):
    for fe_, suf in (("no", ""), ("si", "FE")):
        r = one(df, modelo=modelo, exclusion=exclusion, efectos_campania=fe_, termino=term)
        coef(prefix + suf, r, d)
    mac(prefix + "Excl", int(r.obs_excluidas))
    mac(prefix + "N", int(r.n))
    mac(prefix + "G", int(r.campanias))
    return r


r = mag("Screen", re_, "v1_dic_feb", "umbral_0.01", "Dv1")
rs = one(re_, modelo="v1_dic_feb", exclusion="umbral_0.01", efectos_campania="no", termino="Dv1")
mac("Screentlo", num(rs.ic95_inf_t))
mac("Screenthi", num(rs.ic95_sup_t))
mac("ScreenGminusone", int(rs.gl_t))
full = one(re_, modelo="v1_dic_feb", exclusion="ninguna", efectos_campania="no", termino="Dv1")
if not (float(full.ic95_inf) < float(rs.coef) < float(full.ic95_sup)
        and float(rs.ic95_inf) < float(full.coef) < float(rs.ic95_sup)):  # text: "each estimate lies in the other's interval"
    raise SystemExit("1% screen and full-panel estimates no longer lie within each other's intervals")
if float(one(re_, modelo="v1_dic_feb", exclusion="umbral_0.01", efectos_campania="si", termino="Dv1").coef) >= \
        float(one(fe, modelo="v1_dic_feb", efectos_campania="si", termino="Dv1").coef):  # text: "falls with season effects"
    raise SystemExit("season-FE slope no longer falls under the 1% screen")
mac("ScreenSeasonsDropped", int(one(fe, modelo="v1_dic_feb", efectos_campania="no", termino="Dv1").campanias) - int(r.campanias))
# Seasons the 1% screen removes = destination seasons of the marked yield transitions (r2 revision; checked
# against the screen's own counts of dropped seasons and observations).
dropped = list(my.campania_hasta)
if len(dropped) != int(one(fe, modelo="v1_dic_feb", efectos_campania="no", termino="Dv1").campanias) - int(r.campanias) \
        or int(pan[pan.c.astype(int).isin(my.c_hasta.astype(int))].shape[0]) != int(r.obs_excluidas):
    raise SystemExit("seasons dropped by the 1% screen are not the destinations of the marked transitions")
mac("ScreenDroppedList", ", ".join(dropped))
# Nationwide change of a transition: 100 x log of the median department yield ratio (ratio_mediana in
# mag_asignacion.csv). Text: of the NLargeChange transitions with the largest absolute nationwide change, the
# screen removes only the destination 2022/23 (the rebound after 2021/22).
K_LARGE = 6
chg = (100 * y.ratio_mediana.astype(float).map(math.log)).abs()
top = y.loc[chg.sort_values(ascending=False).index[:K_LARGE]]
if sorted(set(top.campania_hasta) & set(dropped)) != ["2022/23"] or \
        float(one(y, campania_hasta="2022/23").ratio_mediana) <= 1:
    raise SystemExit("the screen no longer removes only the 2022/23 rebound among the largest nationwide changes")
mac("NLargeChangeWord", {6: "six"}[K_LARGE])
mac("LargeChangeList", ", ".join(sorted(top.campania_hasta)))
# Text: across the December-February screen variants the pooled slope ranges from Partial to Strict, the 1%
# screen is about half the full panel, and with season effects or in differences no variant excludes zero.
pooled_var = {k: float(one(d_, modelo="v1_dic_feb", exclusion=e, efectos_campania="no", termino="Dv1").coef)
              for k, d_, e in (("strict", re_, "umbral_1e-6"), ("screen", re_, "umbral_0.01"),
                               ("partial", va, "parcial_inliers_0.01"), ("union", va, "union_0.01"))}
if min(pooled_var, key=pooled_var.get) != "partial" or max(pooled_var, key=pooled_var.get) != "strict":
    raise SystemExit(f"range of screen variants changed: {pooled_var}")
if not 0.45 <= float(rs.coef) / float(full.coef) <= 0.6:  # text: "about half"
    raise SystemExit("1% screen is no longer about half the full-panel slope")
fe_rows = [one(d_, modelo=m_, exclusion=e, efectos_campania="si", termino=t_)
           for d_, m_, e, t_ in ((re_, "v1_dic_feb", "umbral_1e-6", "Dv1"), (re_, "v1_dic_feb", "umbral_0.01", "Dv1"),
                                 (re_, "v3_nov_ene", "umbral_0.01", "D"), (va, "v1_dic_feb", "parcial_inliers_0.01", "Dv1"),
                                 (va, "v1_dic_feb", "union_0.01", "Dv1"))]
if any(float(q.ic95_inf) > 0 or float(q.ic95_sup) < 0 for q in fe_rows):
    raise SystemExit("a screen variant with season effects now excludes zero")
mag("Strict", re_, "v1_dic_feb", "umbral_1e-6", "Dv1")
mag("ScreenNJ", re_, "v3_nov_ene", "umbral_0.01", "D")
mag("Partial", va, "v1_dic_feb", "parcial_inliers_0.01", "Dv1")
mag("Union", va, "v1_dic_feb", "union_0.01", "Dv1")
for fe_ in ("no", "si"):
    j = one(va, modelo="v1_dic_feb", exclusion="conjunta_0.01", efectos_campania=fe_, termino="Dv1")
    s = one(re_, modelo="v1_dic_feb", exclusion="umbral_0.01", efectos_campania=fe_, termino="Dv1")
    if float(j.coef) != float(s.coef):
        raise SystemExit("joint mark no longer equals the yield-only result")

di = read("sensibilidad/mag_diferencias.csv")
coef("DiffDJF", one(di, modelo="v1_dic_feb", termino="d_Dv1"))
coef("DiffNDJ", one(di, modelo="v3_nov_ene", termino="d_D"))
mac("DiffPairs", int(one(di, modelo="v1_dic_feb", termino="d_Dv1").n_pares))
mac("DiffTrans", int(one(di, modelo="v1_dic_feb", termino="d_Dv1").transiciones))
if any(float(one(di, modelo=m_, termino=t_).ic95_inf) > 0 or float(one(di, modelo=m_, termino=t_).ic95_sup) < 0
       for m_, t_ in (("v1_dic_feb", "d_Dv1"), ("v3_nov_ene", "d_D"))):  # text: differences show no detectable link
    raise SystemExit("a differences slope now excludes zero")
# Differences without the marked pairs, and without them plus the two nearly allocated transitions.
# Text: without the marked pairs both intervals include zero; adding the nearly allocated transitions, the
# December-February interval excludes zero with 1.96 but not with t(G-1), and the November-January one includes it.
dx = read("sensibilidad/mag_diferencias_exclusion.csv")
for k, e in (("DiffExcl", "umbral_0.01"), ("DiffCasi", "umbral_0.01+casi_asignada")):
    rd = one(dx, exclusion=e, modelo="v1_dic_feb", termino="d_Dv1")
    coef(k + "DJF", rd, t17=True)
    coef(k + "NDJ", one(dx, exclusion=e, modelo="v3_nov_ene", termino="d_D"))
    mac(k + "Pairs", int(rd.n_pares))
    mac(k + "Trans", int(rd.transiciones))
    mac(k + "Gminusone", int(rd.gl_t))
ex = lambda r_, lo, hi: float(r_[lo]) > 0 or float(r_[hi]) < 0
r_e = [one(dx, exclusion="umbral_0.01", modelo=m_, termino=t_) for m_, t_ in (("v1_dic_feb", "d_Dv1"), ("v3_nov_ene", "d_D"))]
r_c = one(dx, exclusion="umbral_0.01+casi_asignada", modelo="v1_dic_feb", termino="d_Dv1")
r_cn = one(dx, exclusion="umbral_0.01+casi_asignada", modelo="v3_nov_ene", termino="d_D")
if any(ex(q, "ic95_inf", "ic95_sup") for q in r_e) or not ex(r_c, "ic95_inf", "ic95_sup") \
        or ex(r_c, "ic95_inf_t", "ic95_sup_t") or float(r_c.coef) >= 0 or ex(r_cn, "ic95_inf", "ic95_sup") \
        or float(r_e[0].coef) >= 0:
    raise SystemExit("pattern of the differences without marked pairs changed")
casi = list(y[y.casi_asignada == "TRUE"].campania_hasta)
if casi != ["2011/12", "2012/13"]:
    raise SystemExit(f"nearly allocated yield transitions changed: {casi}")
# Origin-season filter (drops c-1 of each marked transition). Text: it removes 2021/22 entirely.
og = read("sensibilidad/asignacion_mag_origen.csv")
ro = mag("Origin", og, "v1_dic_feb", "origen_0.01", "Dv1")
mag("OriginNJ", og, "v3_nov_ene", "origen_0.01", "D")
if "2021" not in str(ro.campanias_con_exclusiones).split(";"):
    raise SystemExit("origin filter no longer drops 2021/22")
# Check: "removes 2021/22 entirely" checked on the panel itself. Rebuild the origin keys
# (department, c_desde) of every marked yield transition, as claves_origen() in sensibilidad_asignacion_mag.R,
# and require zero 2021/22 rows left, with the kept and dropped counts equal to those of the estimate.
k_o = {(d_, int(r_.c_desde)) for r_ in my.itertuples() for d_ in str(r_.deptos).split(";")}
kept_o = pan[[(g_, int(c_)) not in k_o for g_, c_ in zip(pan.id_geo, pan.c)]]
if (pan.c.astype(int) == 2021).sum() == 0 or (kept_o.c.astype(int) == 2021).sum() != 0:
    raise SystemExit("origin filter no longer leaves zero 2021/22 rows in the panel")
if len(kept_o) != int(ro.n) or len(pan) - len(kept_o) != int(ro.obs_excluidas):
    raise SystemExit("origin keys rebuilt from the panel do not match the origin estimate")

# ---------------------------------------------------------------- measurement break (panel)
first = pan.groupby("id_geo").c.min()
new21 = sorted(first[first == 2021].index)
if new21 != ["PY-12", "PY-15"]:
    raise SystemExit(f"departments entering in 2021/22 changed: {new21}")
p3 = sorted(pan[pan.id_geo == "PY-03"].c.astype(int))
if p3 != [2009, 2010, 2021, 2022, 2023, 2024]:
    raise SystemExit(f"PY-03 seasons changed: {p3}")
mac("PYthreeArea", num(pan[(pan.id_geo == "PY-03") & (pan.c == 2009)].superficie.iloc[0], 1))
for d, k in (("PY-16", "Sixteen"), ("PY-17", "Seventeen")):
    mac(f"Area{k}Before", num(one(pan, id_geo=d, c=2018).superficie, 0))
    mac(f"Area{k}After", num(one(pan, id_geo=d, c=2019).superficie, 0))

# ---------------------------------------------------------------- leave one season out (v3)
lo = one(read("v3/validacion_dejar_campania_fuera.csv"), c="total")
for k, col in (("Base", "base"), ("vOne", "v1"), ("vThree", "v3"), ("Ndvi", "ndvi")):
    mac(f"Loo{k}", num(lo[col]))
if one(read("v3/decision.csv")).principal != "v1":
    raise SystemExit("v3 decision no longer keeps v1")

# ---------------------------------------------------------------- expanding window (v4)
cb = read("v4/comparacion_base.csv")
ve = read("v4/validacion_expansiva.csv")
tot = one(ve, c="total")
mac("ExpN", int(tot.n))
mac("ExpSeasons", len(ve) - 1)
mac("ExpFirst", season(ve[ve.c != "total"].c.astype(int).min()))
mac("ExpLast", season(ve[ve.c != "total"].c.astype(int).max()))
for k, col in (("Base", "rmse_base"), ("vOne", "rmse_v1"), ("vThree", "rmse_v3"), ("Ndvi", "rmse_ndvi")):
    mac(f"Exp{k}", num(tot[col]))
for k, mo in (("vOne", "v1"), ("vThree", "v3"), ("Ndvi", "ndvi")):
    r = one(cb, modelo=mo)
    mac(f"Wins{k}", int(r.gana))
    mac(f"Psign{k}", num(r.p_signos, 2))
    mac(f"Lower{k}", "yes" if r.mejora == "TRUE" else "no")
    mac(f"Robust{k}", "yes" if r.robusta == "TRUE" else "no")
s = ve[ve.c != "total"].copy()
s["n"] = s.n.astype(int)
o = s[s.c.astype(int) != 2021]
for k, col in (("Base", "rmse_base"), ("vOne", "rmse_v1"), ("vThree", "rmse_v3"), ("Ndvi", "rmse_ndvi")):
    mac(f"NoTO{k}", num(math.sqrt((o.n * o[col].astype(float) ** 2).sum() / o.n.sum())))
mac("NoTON", int(o.n.sum()))
for c, k in ((2021, "TO"), (2014, "Fourteen"), (2015, "Fifteen"), (2017, "Seventeen")):
    r = one(ve, c=c)
    dd = 2 if k == "Seventeen" else 1
    mac(f"Rmse{k}Base", num(r.rmse_base, dd))
    mac(f"Rmse{k}vOne", num(r.rmse_v1, dd))
    mac(f"Prod{k}Base", num(r.err_prod_pct_base, 0 if k != "TO" else 0))
    mac(f"Prod{k}vOne", num(r.err_prod_pct_v1, 0 if k != "TO" else 1))
ro = read("sensibilidad/v4_resumen_objetivos.csv")
for k, mo in (("Base", "base"), ("vOne", "v1"), ("vThree", "v3")):
    mac(f"MedProd{k}", num(one(ro, modelo=mo).mediana_abs_err_prod_pct))
if num(one(ro, modelo="v1").rmse_sin_2021_22) != num(math.sqrt((o.n * o.rmse_v1.astype(float) ** 2).sum() / o.n.sum())):
    raise SystemExit("RMSE without 2021/22 differs between v4 and the release summary")
mac("TOdeptPanel", int(one(ro, modelo="v1").deptos_panel_2021_22))
mac("TOdeptEval", int(one(ro, modelo="v1").deptos_evaluados_2021_22))
ct = read("sensibilidad/v4_contribucion_por_campania.csv")
mac("ShareTO", num(one(ct, modelo="v1", c=2021).participacion_pct, 0))
for c, k in ((2014, "Fourteen"), (2015, "Fifteen"), (2024, "TwentyFour"), (2018, "Eighteen")):
    mac(f"Share{k}", num(one(ct, modelo="v1", c=c).participacion_pct, 0))
# Derived from validacion_expansiva.csv (simple counts and a pooled RMSE):
# wins of the December-February model outside 2021/22 and the aggregate RMSE without 2014/15, 2015/16 and 2021/22.
w = s[s.c.astype(int) != 2021]
mac("WinsNoTOvOne", int((w.rmse_v1.astype(float) < w.rmse_base.astype(float)).sum()))
mac("SeasonsNoTO", len(w))
if int(one(cb, modelo="v1").gana) - int(float(one(ve, c=2021).rmse_v1) < float(one(ve, c=2021).rmse_base)) != int((w.rmse_v1.astype(float) < w.rmse_base.astype(float)).sum()):
    raise SystemExit("wins outside 2021/22 inconsistent with comparacion_base")
z = s[~s.c.astype(int).isin([2014, 2015, 2021])]
for k, col in (("Base", "rmse_base"), ("vOne", "rmse_v1")):
    mac(f"NoThree{k}", num(math.sqrt((z.n * z[col].astype(float) ** 2).sum() / z.n.sum())))
mac("NoThreeN", int(z.n.sum()))
# Training seasons of the first two target seasons (r2 revision): panel seasons before each target.
for c, k in ((2014, "TrainFourteen"), (2015, "TrainFifteen")):
    mac(k + "Word", WORD[int((pan.c.drop_duplicates().astype(int) < c).sum())])
if season(ve[ve.c != "total"].c.astype(int).min()) != "2014/15":
    raise SystemExit("first target season is no longer 2014/15")

# ---------------------------------------------------------------- implied in-sample adjustment
pi = read("v3/perdida_implicita_por_campania.csv")
r = one(pi, campania="2021/22", modelo="v1")
mac("AdjTOMt", num(float(r.perdida_t) / 1e6, 2))
mac("AdjTOPct", num(r.perdida_pct_produccion, 0))
mac("AdjThirteenPct", num(one(pi, campania="2013/14", modelo="v1").perdida_pct_produccion, 1))

(here / "numbers.tex").write_text("% Generated by paper/make_numbers.py from results/; do not edit.\n"
                                  + "\n".join(out) + "\n")
print(f"wrote {len(out)} macros to {here / 'numbers.tex'}")
