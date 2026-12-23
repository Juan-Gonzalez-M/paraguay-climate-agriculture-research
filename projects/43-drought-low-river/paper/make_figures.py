"""Draw paper/figures/*.pdf from the exploration outputs (same inputs as make_numbers.py).

Usage: python3 paper/make_figures.py   (from the project folder).
"""
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Patch
import pandas as pd

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "data" / "derived"
DAT = OUT
FIG = HERE / "figures"
FIG.mkdir(exist_ok=True)
plt.style.use(HERE / "style" / "pub.mplstyle")
BLUE, VERM, GREEN, ORANGE, GREY = "#0072B2", "#D55E00", "#009E73", "#E69F00", "#999999"
START = pd.Timestamp("1981-03-01")

b = pd.read_csv(OUT / "BLOQUES.csv", parse_dates=["ini", "fin"])
b = b[(b.def_sequia == "principal") & (b.def_bajante == "principal")]
sp = pd.read_csv(OUT / "spei3_ponderado_mensual.csv", parse_dates=["fecha"])
# The monthly river levels are not redistributed. Without them, the published timeline figures are kept.
HAS_RIVER = (DAT / "asuncion_mensual.csv").exists()
if HAS_RIVER:
    asu = pd.read_csv(DAT / "asuncion_mensual.csv", parse_dates=["mes"])
    asu = asu[asu.mes >= START].set_index("mes").nivel_medio
camp = pd.read_csv(OUT / "SEQUIA_CAMPANAS.csv")
dry = camp[(camp.definicion == "principal") & camp.seca].campania.tolist()


def shade(ax):
    for _, r in b.iterrows():
        col = ORANGE if r.tipo == "mixto" else GREY
        ax.axvspan(r.ini, r.fin, color=col, alpha=0.30 if r.tipo == "mixto" else 0.22, lw=0)


def figure_1(w, h, name):
    fig, (a1, a2) = plt.subplots(2, 1, figsize=(w, h), sharex=True, height_ratios=[1, 1.2])
    shade(a1)
    a1.plot(sp.fecha, sp.spei, color=BLUE, lw=0.6)
    a1.axhline(-1.5, color=VERM, lw=0.8, ls="--")
    feb = sp[(sp.fecha.dt.month == 2) & sp.fecha.dt.year.isin(dry)]
    a1.scatter(feb.fecha, feb.spei, color=VERM, s=14, zorder=3)
    a1.set_ylabel("SPEI-3")
    # Both labels sit in the margin left by the axis limits, so that they do not cover the series.
    a1.set_ylim(bottom=-4.0)
    a1.text(pd.Timestamp("1982-06-01"), -3.9, "drought threshold", color=VERM, fontsize=7.5, va="bottom")
    shade(a2)
    # Drawn as an image, not as vector paths: the monthly levels are not redistributed.
    a2.plot(asu.index, asu.values, color=BLUE, lw=0.7, rasterized=True)
    a2.axvline(pd.Timestamp("2020-01-01"), color="#1A1A1A", lw=0.7, ls=":")
    a2.set_ylim(top=asu.max() * 1.25)
    a2.text(pd.Timestamp("2019-06-01"), asu.max() * 1.22, "gauge datum unconfirmed", fontsize=7.5, ha="right",
            va="top", color="#1A1A1A")
    a2.set_ylabel("Asunción (m)")
    a2.set_xlim(START, asu.index.max() + pd.Timedelta(days=31))
    a1.legend(handles=[Patch(color=ORANGE, alpha=0.5, label="Drought and low river"),
                       Patch(color=GREY, alpha=0.4, label="Low river only")], loc="lower left",
              bbox_to_anchor=(0, 1.0), ncol=2)
    fig.savefig(FIG / name, dpi=150, metadata={"CreationDate": None})
    plt.close(fig)


def figure_2(w, h, name):
    s = pd.read_csv(OUT / "SOJA_COSECHAS.csv")
    s = s[s.cosecha.between(2004, 2025)]
    fig, ax = plt.subplots(figsize=(w, h))
    x = s.cosecha
    cols = [VERM if y in dry else BLUE for y in x]
    ax.bar(x - 0.2, s["prod"] / 1e6, width=0.4, color=cols, alpha=0.45, label="Production")
    ax.bar(x + 0.2, s.x12 / 1e6, width=0.4, color=cols, label="Grain exports, 12 months")
    ax.set_ylabel("Million tonnes")
    ax.set_xticks(range(2004, 2026, 2))
    ax.legend(handles=[Patch(color=BLUE, alpha=0.45, label="Production"),
                       Patch(color=BLUE, label="Grain exports in the 12 months from February"),
                       Patch(color=VERM, alpha=0.45, label="Drought harvests: production"),
                       Patch(color=VERM, label="Drought harvests: grain exports")], loc="upper left")
    ax.set_ylim(0, s["prod"].max() / 1e6 * 1.28)
    fig.savefig(FIG / name, metadata={"CreationDate": None})
    plt.close(fig)


def figure_3(w, h, name):
    d = pd.read_csv(OUT / "RIO_DMH_RESIDUO_ASU_PIL.csv")
    d = d[d.anio >= 1981]
    fig, ax = plt.subplots(figsize=(w, h))
    bars = ax.bar(d.anio, d.res, width=0.75, color=[VERM if y >= 2020 else BLUE for y in d.anio])
    bars[-1].set_alpha(0.45); bars[-1].set_hatch("////")  # last year partial (data end in September)
    ax.axhline(0, color="#1A1A1A", lw=0.6)
    ax.axvline(2019.5, color="#1A1A1A", lw=0.7, ls=":")
    ax.set_ylabel("Asunción vs. Pilar (m)")
    fig.savefig(FIG / name, metadata={"CreationDate": None})
    plt.close(fig)


if HAS_RIVER:
    figure_1(6.3, 4.2, "fig_timeline.pdf")
    figure_1(5.3, 2.3, "fig_timeline_slides.pdf")
else:
    print("asuncion_mensual.csv not present: published timeline figures kept")
figure_2(6.3, 3.0, "fig_soy.pdf")
figure_2(5.3, 2.25, "fig_soy_slides.pdf")
figure_3(5.3, 1.95, "fig_gauge_slides.pdf")
print("figures written to", FIG)
