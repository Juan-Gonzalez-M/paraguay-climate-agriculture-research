#!/usr/bin/env python3
"""Draw paper/figures/*.pdf from the published results/ of project 10 (never results/_runs).

Usage: python3 paper/make_figures.py [results_dir]
"""
import sys
from pathlib import Path

import matplotlib

matplotlib.use("pdf")
import matplotlib.pyplot as plt  # noqa: E402
import pandas as pd  # noqa: E402
from matplotlib import ticker  # noqa: E402

here = Path(__file__).resolve().parent
R = Path(sys.argv[1]) if len(sys.argv) > 1 else here.parent / "results"
F = here / "figures"
F.mkdir(exist_ok=True)

# Common style (paper/style/pub.mplstyle): Computer Modern, 9 pt, Okabe-Ito colour-blind-safe palette.
# Figures are drawn at their printed size (FULL = text width of the note) and included without scaling.
plt.style.use(here / "style" / "pub.mplstyle")
plt.rcParams["svg.hashsalt"] = "p10"
BLUE, ORANGE, AQUA = "#0072B2", "#D55E00", "#009E73"
INK, MUTED, GRID = "#1A1A1A", "#666666", "#E6E6E6"
FULL, HALF = 6.5, 4.6
META = {"CreationDate": None, "Creator": None, "Producer": None}


class TypoMinusFormatter(ticker.ScalarFormatter):
    """Mathtext minus for negative ticks on slides (cmss10 has no U+2212 glyph)."""

    def __call__(self, x, pos=None):
        s = super().__call__(x, pos)
        return "$-$" + s[1:] if s.startswith("-") else s


def save(fig, name, typo_minus=False):
    if typo_minus:
        for ax in fig.axes:
            for axis in (ax.xaxis, ax.yaxis):
                if type(axis.get_major_formatter()) is ticker.ScalarFormatter:
                    axis.set_major_formatter(TypoMinusFormatter(useMathText=False))
    fig.savefig(F / name, metadata=META)
    plt.close(fig)


def read(name):
    df = pd.read_csv(R / name, keep_default_na=False)
    for col in df.columns:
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


def season(c):
    c = int(c)
    return f"{c}/{str(c + 1)[-2:]}"


# (a) December-February drought slope across samples ------------------------------------------------
def fig_coef(size, name, compact=False, keep=None):
    """keep: optional list of row indices to draw (the slides split samples and measurement screens)."""
    fe = read("sensibilidad/efectos_fijos_campania.csv")
    el = read("sensibilidad/eliminacion_campania.csv")
    re_ = read("sensibilidad/asignacion_mag_reestimacion.csv")
    va = read("sensibilidad/asignacion_mag_variantes.csv")
    rows = [  # (label, pooled row, season-FE row or None)
        ("All seasons" if compact else
         f"Full panel ({int(one(fe, modelo='v1_dic_feb', efectos_campania='no', termino='Dv1').n)} obs.)",
         one(fe, modelo="v1_dic_feb", efectos_campania="no", termino="Dv1"),
         one(fe, modelo="v1_dic_feb", efectos_campania="si", termino="Dv1")),
        ("No 2021/22" if compact else "Without 2021/22",
         one(el, modelo="v1_dic_feb", efectos_campania="no", campanias_excluidas="2021/22", termino="Dv1"), None),
        ("No 3 droughts" if compact else "Without 2008/09, 2011/12, 2021/22",
         one(el, modelo="v1_dic_feb", efectos_campania="no", campanias_excluidas="2008/09+2011/12+2021/22",
             termino="Dv1"), None),
        ("Strict screen" if compact else "MAG transitions dropped, strict screen",
         one(re_, modelo="v1_dic_feb", exclusion="umbral_1e-6", efectos_campania="no", termino="Dv1"), None),
        ("1% screen" if compact else "MAG transitions dropped, 1% screen",
         one(re_, modelo="v1_dic_feb", exclusion="umbral_0.01", efectos_campania="no", termino="Dv1"),
         one(re_, modelo="v1_dic_feb", exclusion="umbral_0.01", efectos_campania="si", termino="Dv1")),
        ("Partial screen" if compact else "MAG, partial allocation",
         one(va, modelo="v1_dic_feb", exclusion="parcial_inliers_0.01", efectos_campania="no", termino="Dv1"),
         one(va, modelo="v1_dic_feb", exclusion="parcial_inliers_0.01", efectos_campania="si", termino="Dv1")),
        ("Yield or area screen" if compact else "MAG, yield or area marks",
         one(va, modelo="v1_dic_feb", exclusion="union_0.01", efectos_campania="no", termino="Dv1"),
         one(va, modelo="v1_dic_feb", exclusion="union_0.01", efectos_campania="si", termino="Dv1")),
    ]
    if keep is not None:
        rows = [rows[i] for i in keep]
    fig, ax = plt.subplots(figsize=size)
    off = 0.17
    for i, (lab, p, f) in enumerate(rows):
        o = off if f is not None else 0  # rows with one series are not shifted
        for r, dy, col, mk, lg in ((p, -o, BLUE, "o", "Pooled"), (f, o, ORANGE, "s", "With season effects")):
            if r is None:
                continue
            c, lo, hi = float(r.coef), float(r.ic95_inf), float(r.ic95_sup)
            ax.plot([lo, hi], [i + dy, i + dy], color=col, lw=1.2, zorder=2)
            ax.scatter(c, i + dy, s=26, color=col, marker=mk, edgecolor="white", lw=1, zorder=3,
                       label=lg if i == 0 else None)
    ax.axvline(0, color=MUTED, lw=0.8, zorder=1)
    ax.set_yticks(range(len(rows)))
    ax.set_yticklabels([r[0] for r in rows])
    ax.set_ylim(len(rows) - 0.4, -0.6)  # inverted, with a margin below the last row
    ax.grid(axis="y", visible=False)
    ax.set_xlabel("drought slope (log points per unit)" if compact else
                  "drought slope (100 $\\times$ log yield per SPEI-3 unit) and 95% interval")
    ax.legend(loc="lower center", bbox_to_anchor=(0.5, 1.0), ncol=2)
    save(fig, name, typo_minus=compact)


# (b) Expanding-window RMSE by target season ----------------------------------------------------------
def fig_rmse(size, name, compact=False):
    ve = read("v4/validacion_expansiva.csv")
    s = ve[ve.c != "total"].copy()
    s["c"] = s.c.astype(int)
    s = s.sort_values("c")
    x = range(len(s))
    fig, ax = plt.subplots(figsize=size)
    w = 0.38
    ax.bar([i - w / 2 for i in x], s.rmse_base.astype(float), w, color=MUTED, label="No-climate baseline")
    ax.bar([i + w / 2 for i in x], s.rmse_v1.astype(float), w, color=BLUE, label="Drought + heat model")
    ax.set_xticks(list(x))
    ax.set_xticklabels([season(c) if not compact else f"{str(c)[-2:]}" for c in s.c],
                       rotation=0 if compact else 45, ha="center" if compact else "right")
    ax.grid(axis="x", visible=False)
    ax.set_ylabel("average error (log points)" if compact else "RMSE, 100 $\\times$ log yield")
    ax.set_xlabel("target season (starting year, 20xx)" if compact else "target season")
    i21 = list(s.c).index(2021)
    ax.annotate("2021/22", xy=(i21 - w / 2, float(s.rmse_base.iloc[i21])), xytext=(0, 3),
                textcoords="offset points", ha="center", va="bottom", fontsize=8, color=INK)
    ax.set_ylim(0, 1.12 * float(s.rmse_base.astype(float).max()))
    ax.legend(loc="upper left", ncol=1)
    save(fig, name, typo_minus=compact)


# (c) MAG ratios between consecutive seasons ----------------------------------------------------------
FLOOR = 1e-6


def fig_mag(size, name, compact=False):
    """Note: one row per transition. Slides (compact): one column per transition, labels at 8 pt.
    Yield (circles) is drawn above area (squares) and the two are offset so that neither hides the other."""
    ma = read("sensibilidad/mag_asignacion.csv")
    y = ma[ma.variable == "soja_rendimiento"].reset_index(drop=True)
    a = ma[ma.variable == "soja_superficie"].reset_index(drop=True)
    if list(y.campania_desde) != list(a.campania_desde):
        raise SystemExit("yield and area transitions do not align")
    fig, ax = plt.subplots(figsize=size)
    off = 0.24
    for df, col, mk, lab, dy, sz, z in ((y, BLUE, "o", "Yield", -off, 22, 4), (a, ORANGE, "s", "Area", off, 16, 3)):
        v = df.dispersion.astype(float).clip(lower=FLOOR)
        marked = df.factor_comun == "TRUE"
        idx = [i + dy for i in range(len(df))]
        for sel, filled in ((marked, True), (~marked, False)):
            pos = [ii for ii, m in zip(idx, sel) if m]
            val = [vv for vv, m in zip(v, sel) if m]
            xy = (pos, val) if compact else (val, pos)
            kw = dict(color=col, edgecolor="white", lw=0.6) if filled else dict(facecolor="white", edgecolor=col, lw=0.9)
            ax.scatter(*xy, s=sz, marker=mk, zorder=z, label=f"{lab}, {'below' if filled else 'above'} 1%", **kw)
    labels = [f"{d[2:]}$\\to${h[2:]}" if compact else f"{d}$\\to${h[-5:]}"
              for d, h in zip(y.campania_desde, y.campania_hasta)]
    val_axis, cat_axis = (ax.yaxis, ax.xaxis) if compact else (ax.xaxis, ax.yaxis)
    (ax.axhline if compact else ax.axvline)(0.01, color=INK, lw=0.8, ls="--", zorder=1)
    (ax.set_yscale if compact else ax.set_xscale)("log")
    (ax.set_ylim if compact else ax.set_xlim)(FLOOR / 2, 30)
    val_axis.set_major_locator(ticker.FixedLocator([1e-6, 1e-4, 1e-2, 1]))
    val_axis.set_major_formatter(ticker.FixedFormatter(["$\\leq$0.0001%", "0.01%", "1%", "100%"]))
    val_axis.set_minor_locator(ticker.NullLocator())
    if compact:  # every transition labelled (origin -> destination season) at 8 pt
        ax.set_xticks(range(len(y)))
        ax.set_xticklabels(labels, rotation=90, fontsize=8)
        ax.set_xlim(-0.6, len(y) - 0.4)
        ax.grid(axis="x", visible=False)
        ax.set_ylabel("spread across departments")
    else:
        ax.set_yticks(range(len(y)))
        ax.set_yticklabels(labels, fontsize=7.5)
        ax.set_ylim(len(y) - 0.4, -0.6)
        ax.grid(axis="y", visible=False)
        ax.set_xlabel("relative range of department ratios between consecutive seasons, (max $-$ min)/median, log scale")
    ax.legend(loc="lower center", bbox_to_anchor=(0.5, 1.0), ncol=2 if compact else 4, columnspacing=1.0,
              handletextpad=0.3)
    save(fig, name)


fig_coef((FULL, 2.7), "fig_coef.pdf")
fig_rmse((HALF, 2.5), "fig_rmse.pdf")
fig_mag((FULL, 3.2), "fig_mag.pdf")
SLIDE_RC = {"font.family": "sans-serif", "font.sans-serif": ["cmss10", "DejaVu Sans"],
            "mathtext.fontset": "stixsans", "axes.unicode_minus": False, "axes.formatter.use_mathtext": False,
            "font.size": 9, "axes.labelsize": 9, "axes.titlesize": 9, "xtick.labelsize": 8,
            "ytick.labelsize": 8, "legend.fontsize": 8}
with plt.rc_context(SLIDE_RC):
    fig_coef((3.1, 2.15), "slides_coef.pdf", compact=True, keep=[0, 1, 2])
    fig_coef((3.1, 2.15), "slides_screen.pdf", compact=True, keep=[0, 3, 4, 5, 6])
    fig_rmse((3.0, 2.1), "slides_rmse.pdf", compact=True)
    fig_mag((3.05, 2.12), "slides_mag.pdf", compact=True)
print(f"wrote figures to {F}")
