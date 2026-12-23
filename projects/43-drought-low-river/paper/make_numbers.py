"""Write paper/numbers.tex and the table bodies paper/tab_*.tex from the outputs of the exploration.

Usage: python3 paper/make_numbers.py (from the project folder). Reads ../data/derived/*.csv; nothing is typed
by hand. Every number in the brief comes from a macro written here.
"""
from pathlib import Path
import pandas as pd

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "data" / "derived"
DAT = OUT

macros = {}


def m(name, value):
    assert name.isalpha(), name
    macros[name] = value


def pct(x, d=0):
    return f"{100 * x:.{d}f}"


def mt(x, d=1):
    return f"{x / 1e6:.{d}f}"


def num(x, d=2):
    s = f"{x:.{d}f}"
    return s.replace("-", "$-$")


MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
          "November", "December"]


def mon(d):
    d = pd.Timestamp(d)
    return f"{MONTHS[d.month - 1][:3]} {d.year}"


# ---------- 1. Blocks (main definition, since March 1981) ----------
b = pd.read_csv(OUT / "BLOQUES.csv", parse_dates=["ini", "fin"])
b = b[(b.def_sequia == "principal") & (b.def_bajante == "principal")].sort_values("ini")
cnt = b.tipo.value_counts()
m("nMixed", str(cnt.get("mixto", 0)))
m("nRiverOnly", str(cnt.get("solo_bajante", 0)))
m("nDroughtOnly", str(cnt.get("solo_sequia", 0)))
spei_y = pd.read_csv(OUT / "SEQUIA_CAMPANAS.csv")
spei_y = spei_y[spei_y.definicion == "principal"]
m("firstCampaign", str(int(spei_y.campania.min())))
m("nCampaigns", str(len(spei_y)))
m("nDroughtCampaigns", str(int(spei_y.seca.sum())))
assert list(spei_y.loc[spei_y.seca, "campania"]) == [2012, 2022]
m("speiMinTwelve", num(spei_y.loc[spei_y.campania == 2012, "spei_ind"].item()))
m("speiMinTwentyTwo", num(spei_y.loc[spei_y.campania == 2022, "spei_ind"].item()))
mix22 = b[(b.tipo == "mixto") & (pd.to_numeric(b.campanias_secas, errors="coerce") == 2022)]
m("daysMixTwentyTwo", str(int(mix22.duracion_dias.item())))
# river-only blocks since 2006 and outside 2019-2022, and how many start in 2023 or later
ro = b[b.tipo == "solo_bajante"]
ro06 = ro[(ro.ini.dt.year >= 2006) & (~ro.toca_2019_2022)]
m("nRiverOnlySinceSix", str(len(ro06)))
m("nRiverOnlySinceSixLate", str(int((ro06.ini.dt.year >= 2023).sum())))
# river-only blocks that start in 2020 or later (period of the gauge caveat)
WORD = {2: "two", 3: "three", 4: "four", 5: "five", 6: "six", 7: "seven"}
m("nRiverOnlyWord", WORD[len(ro)])
m("nRiverOnlyRecentWord", WORD[int((ro.ini.dt.year >= 2020).sum())])

TIPO = {"solo_bajante": "Low river only", "mixto": "Drought and low river", "solo_sequia": "Drought only"}
rows = []
for _, r in b.iterrows():
    camp = "" if pd.isna(r.campanias_secas) or str(r.campanias_secas) in ("", "nan") else str(int(float(r.campanias_secas)))
    spei = "" if pd.isna(r.spei_min) else num(r.spei_min)
    end = mon(r.fin) + ("$^{a}$" if r.fin == b.fin.max() else "")
    rows.append(f"{TIPO[r.tipo]} & {mon(r.ini)} & {end} & {int(r.duracion_dias)} & {num(r.nivel_min)} & "
                f"{camp} & {spei} \\\\")
(HERE / "tab_blocks.tex").write_text("\n".join(rows) + "\n")
m("lastDate", pd.Timestamp(b.fin.max()).strftime("%-d %B %Y"))

# ---------- 2. The 12 definitions (appendix) ----------
c = pd.read_csv(OUT / "CONTEO.csv")
c = c[(c.muestra == "fisica") & (~c.sin_2019_2022)]
niv = pd.read_csv(OUT / "NIVELES.csv")
LAB_S = {"principal": "SPEI $\\le -1.5$ (Feb.)", "u100": "SPEI $\\le -1.0$", "u125": "SPEI $\\le -1.25$",
         "u175": "SPEI $\\le -1.75$", "ene_feb": "SPEI $\\le -1.5$ (Jan.--Feb.)"}
LAB_B = {"principal": "30 days below p10, Feb.--Aug.", "a60": "60 days below p10, Mar.--Aug.",
         "p05": "30 days below p5", "p15": "30 days below p15", "pilar": "Pilar gauge instead of Asunci\\'on",
         "anual": "30 days below p10, any month", "ene_ago": "30 days below p10, Jan.--Aug.",
         "recortada": "Trimmed low-river spells"}
rows = []
for _, r in niv.iterrows():
    k = c[(c.def_sequia == r.def_sequia) & (c.def_bajante == r.def_bajante)]
    assert len(k) == 1
    k = k.iloc[0]
    rows.append(f"{LAB_S[r.def_sequia]} & {LAB_B[r.def_bajante]} & {int(k.solo_sequia)} & {int(k.solo_bajante)} & "
                f"{int(k.mixto)} \\\\")
(HERE / "tab_definitions.tex").write_text("\n".join(rows) + "\n")
m("nDefinitions", str(len(niv)))
assert (niv.nivel_conteo_con_2019_2022 == 3).all() and (niv.nivel_conteo_sin_2019_2022 == 3).all()
cc = c.merge(niv[["def_sequia", "def_bajante"]])
m("maxDroughtOnly", str(int(cc.solo_sequia.max())))
m("maxMixed", str(int(cc.mixto.max())))
m("minMixed", str(int(cc.mixto.min())))
m("minRiverOnly", str(int(cc.solo_bajante.min())))
m("maxRiverOnly", str(int(cc.solo_bajante.max())))

# ---------- 3. Climate and river move together ----------
cr = pd.read_csv(OUT / "CORRELACION_REZAGOS.csv")
m("corZero", num(cr[(cr.muestra == "completa") & (cr.rezago_meses == 0)].cor.item()))
m("corFour", f"{cr[(cr.muestra == 'completa') & (cr.rezago_meses == 4)].cor.item():.1f}")

# ---------- 4. Gauge datum caveat ----------
# The monthly river levels are not redistributed. Without them, the two macros that need them keep the
# published value already in numbers.tex.
if (DAT / "asuncion_mensual.csv").exists():
    asu = pd.read_csv(DAT / "asuncion_mensual.csv", parse_dates=["mes"])
    low = asu.loc[asu.nivel_min_diario.idxmin()]
    m("minLevel", num(low.nivel_min_diario))
    m("minLevelYear", str(low.mes.year))
else:
    published = (HERE / "numbers.tex").read_text()
    for name in ("minLevel", "minLevelYear"):
        m(name, published.split("\\newcommand{\\" + name + "}{", 1)[1].split("}\n", 1)[0])
    print("asuncion_mensual.csv not present: minLevel and minLevelYear kept from numbers.tex")
res = pd.read_csv(OUT / "RIO_DMH_RESIDUO_ASU_PIL.csv")
step = -res[res.anio.between(2019, 2021)].escalon
m("stepLow", f"{step.min():.1f}")
m("stepHigh", f"{step.max():.1f}")
assert (res[res.anio.between(2020, 2026)].res < 0).all()

# ---------- 5. Soybean: lost harvest or delayed exports ----------
s = pd.read_csv(OUT / "SOJA_COSECHAS.csv").set_index("cosecha")
# shares and medians are recomputed from the tonnes (the CSV shares are rounded to 3 decimals), so that
# everything is rounded once, at the end
for k in (3, 6, 12):
    s[f"r{k}"] = s[f"x{k}"] / s["prod"]
s["u12"] = s["x12"] / s["prod_usda"]
g = pd.read_csv(OUT / "SOJA_GRUPOS.csv")
normal_years = [int(y) for y in g[(g.grupo == "normal") & (g.produccion != "USDA")].cosechas.item().split()]
nrm = s.loc[normal_years]
ref = pd.Series({"r3": nrm.r3.median(), "r6": nrm.r6.median(), "r12": nrm.r12.median()})
ref_usda = pd.Series({"r12": nrm.u12.median()})
m("nMagNormal", str(int((nrm.fuente_prod == "MAG").sum())))
m("magOnlyTwelve", pct(nrm[nrm.fuente_prod == "MAG"].r12.median()))
m("usdaNormalYears", " and ".join(str(y) for y in nrm.index[nrm.fuente_prod == "USDA"]))
m("nNormal", str(len(normal_years)))
m("refThree", pct(ref.r3))
m("refTwelve", pct(ref.r12))
m("refTwelveUSDA", pct(ref_usda.r12))
for y, w in [(2012, "Twelve"), (2022, "TwentyTwo")]:
    m(f"prodFall{w}", pct(1 - s.loc[y, "prod"] / s.loc[y - 1, "prod"]))
    m(f"expFall{w}", pct(1 - s.loc[y, "x12"] / s.loc[y - 1, "x12"]))
    m(f"share{w}", pct(s.loc[y, "r12"]))
    m(f"shareNext{w}", pct(s.loc[y + 1, "r12"]))
    m(f"shareUSDA{w}", pct(s.loc[y, "x12"] / s.loc[y, "prod_usda"]))
m("prodPrevTwentyTwo", mt(s.loc[2021, "prod"]))
m("prodTwentyTwo", mt(s.loc[2022, "prod"]))
m("prodUSDATwentyTwo", mt(s.loc[2022, "prod_usda"]))
# drop computed from the rounded values shown in Table 2, so text and table agree
m("expDropTwentyTwo", mt(s.loc[2021, "x12"] - s.loc[2022, "x12"]))
gap_mag = ref.r12 * s.loc[2022, "prod"] - s.loc[2022, "x12"]
gap_usda = ref_usda.r12 * s.loc[2022, "prod_usda"] - s.loc[2022, "x12"]
m("gapLow", mt(min(gap_mag, gap_usda)))
m("gapHigh", mt(max(gap_mag, gap_usda)))
assert gap_usda < gap_mag

rows = []
for y in [2011, 2012, 2013, None, 2021, 2022, 2023]:
    if y is None:
        rows.append("\\addlinespace")
        continue
    r = s.loc[y]
    dry = " (drought)" if y in (2012, 2022) else ""
    rows.append(f"{y}{dry} & {mt(r['prod'])} & {mt(r.prod_usda)} & {mt(r.x12)} & {pct(r.r3)} & {pct(r.r12)} & "
                f"{pct(r.u12)} \\\\")
rows.append("\\addlinespace")
rows.append(f"Normal harvests, median & & & & {pct(ref.r3)} & {pct(ref.r12)} & {pct(ref_usda.r12)} \\\\")
(HERE / "tab_soy.tex").write_text("\n".join(rows) + "\n")

# low-river years without drought (February-July of the marketing year)
ro_y = [int(y) for y in g[(g.grupo == "solo_bajante_feb_jul") & (g.produccion != "USDA")].cosechas.item().split()]
gro = s.loc[ro_y][["r3", "r6", "r12"]].median()
m("nLowRiverYears", str(len(ro_y)))
# harvests with a low river in February-July that are dry only under a looser drought threshold (excluded)
sx = s.loc[2004:2025]
excl = sx[sx.bajante_feb_jul & sx.defs_secas.notna() & ~sx.defs_secas.fillna("").str.contains("principal")].index
m("excludedLooser", ", ".join(str(y) for y in excl[:-1]) + " and " + str(excl[-1]))
m("lowRiverThree", pct(gro.r3))
m("lowRiverTwelve", pct(gro.r12))
m("normalThree", pct(nrm.r3.median()))
m("normalTwelve", pct(nrm.r12.median()))
m("normalThreeMin", pct(nrm.r3.min()))
m("normalThreeMax", pct(nrm.r3.max()))
rows = []
for y in ro_y:
    r = s.loc[y]
    note = "$^{a}$" if y in (2013, 2021) else ""
    rows.append(f"{y}{note} & {pct(r.r3)} & {pct(r.r6)} & {pct(r.r12)} \\\\")
rows.append("\\addlinespace")
rows.append(f"Median, low-river years & {pct(gro.r3)} & {pct(gro.r6)} & {pct(gro.r12)} \\\\")
rows.append(f"Median, normal harvests & {pct(nrm.r3.median())} & {pct(nrm.r6.median())} & {pct(nrm.r12.median())} \\\\")
rows.append(f"Range, normal harvests & {pct(nrm.r3.min())}--{pct(nrm.r3.max())} & {pct(nrm.r6.min())}--"
            f"{pct(nrm.r6.max())} & {pct(nrm.r12.min())}--{pct(nrm.r12.max())} \\\\")
(HERE / "tab_lowriver.tex").write_text("\n".join(rows) + "\n")
assert abs(nrm.r3.median() - ref.r3) < 0.002 and abs(nrm.r12.median() - ref.r12) < 0.002

# ---------- 6. The same shares with low-river years classified by the Pilar gauge (appendix) ----------
gp = pd.read_csv(OUT / "SOJA_GRUPOS_PILAR.csv").set_index("cosecha")
assert list(gp.index[gp.grupo_asuncion == "normal"]) == normal_years
assert list(gp.index[gp.grupo_asuncion == "solo_bajante_feb_jul"]) == ro_y
ro_p = list(gp.index[gp.grupo_pilar == "solo_bajante_feb_jul"])
nrm_p, low_p = s.loc[gp.index[gp.grupo_pilar == "normal"]], s.loc[ro_p]
# what the text and the table note say about the groups
assert list(gp.index[gp.cambia]) == [2013, 2023] and (gp.loc[[2013, 2023], "grupo_pilar"] == "normal").all()
assert ro_p == [2020, 2021, 2024]
bs = pd.read_csv(OUT / "BLOQUES_SENSIBILIDADES.csv")
mx = bs[(bs.def_sequia == "principal") & (bs.def_bajante == "pilar") & (bs.tipo == "mixto")]
assert mx[["ini", "fin"]].values.tolist() == [["2020-02-29", "2022-10-06"]]  # "February 2020 to October 2022"
assert nrm_p.r3.min() < low_p.r3.median() < nrm_p.r3.median() and low_p.r12.min() > nrm_p.r12.median()
m("nLowRiverAltWord", WORD[len(ro_p)])
m("lowRiverAltThree", pct(low_p.r3.median()))
m("lowRiverAltTwelve", pct(low_p.r12.median()))
m("normalAltThree", pct(nrm_p.r3.median()))
m("normalAltTwelve", pct(nrm_p.r12.median()))
COLS = ["r3", "r6", "r12", "u12"]
rows = []
for lab, a, p in [("Low river, no drought", s.loc[ro_y], low_p), ("Normal harvests", nrm, nrm_p)]:
    for gauge, d in [("Asunci\\'on", a), ("Pilar", p)]:
        rows.append(f"{lab}, median & {gauge} & {len(d)} & " + " & ".join(pct(d[k].median()) for k in COLS) + " \\\\")
    rows.append("\\addlinespace")
for gauge, d in [("Asunci\\'on", nrm), ("Pilar", nrm_p)]:
    rows.append(f"Normal harvests, range & {gauge} & {len(d)} & "
                + " & ".join(f"{pct(d[k].min())}--{pct(d[k].max())}" for k in COLS) + " \\\\")
(HERE / "tab_soy_gauge.tex").write_text("\n".join(rows) + "\n")

lines = ["% Written by make_numbers.py from the exploration outputs. Do not edit by hand."]
lines += [f"\\newcommand{{\\{k}}}{{{v}}}" for k, v in macros.items()]
(HERE / "numbers.tex").write_text("\n".join(lines) + "\n")
print(f"numbers.tex: {len(macros)} macros; tab_blocks, tab_definitions, tab_soy, tab_lowriver, tab_soy_gauge written")
