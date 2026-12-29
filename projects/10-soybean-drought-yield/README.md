# 10 — Drought, Heat and Soybean Yields in Paraguay: What the Departmental Data Can and Cannot Show

> **Preliminary research in progress.** Results may change.
>
> The views expressed are those of the author and do not necessarily reflect those of the Central Bank of Paraguay.

## Main result

**Reading: a pooled association that attenuates with season fixed effects.**
Its magnitude and precision are sensitive to campaign controls and sample
selection. The design does not identify the effect of drought on yields.

- **Association.** Each unit of December–February SPEI-3 below zero is
  associated with departmental soybean yields lower by 17.9 (100 × log yield,
  about 16%), approximate Driscoll–Kraay 95% interval [8.9; 26.8]
  (`results/v3/coeficientes.csv`; 240 department–seasons, G = 18 seasons).
- **Sensitivity.** Adding season fixed effects reduces the estimated slope
  from 17.9 to 5.7, with an approximate interval of [−2.0; 13.4]. Dropping the
  three drought episodes of the record (2008/09, 2011/12 and 2021/22) jointly,
  the pooled slope is 7.44 [1.65; 13.22]. The attenuation shows that the
  estimate is sensitive to absorbing common season-level variation
  (`results/sensibilidad/efectos_fijos_campania.csv`,
  `results/sensibilidad/eliminacion_campania.csv`).
- **Sample restrictions.** In several season-to-season transitions the
  published departmental yields change in nearly the same proportion, as
  expected if the departmental breakdown follows fixed weights (detail
  below); in those seasons differences across departments carry little
  independent information. Under the 1% screen, which drops the destination
  season of those transitions, the pooled December–February slope falls from 17.9 [8.9; 26.8] to 10.1 [−6.4;
  26.5]; across the screen variants it ranges from 4.3 [−11.6; 20.1] (partial
  allocation) to 17.3 [8.8; 25.9] (strict screen), and with season fixed
  effects it is 0.4 [−7.9; 8.7] under the 1% screen, a reading conditional on
  the official yields of the seasons kept: the interval admits differential
  losses of relevant size. The data cannot tell a loss of precision from a
  weaker association.
- **Retrospective out-of-sample gain.** With coefficients estimated on
  earlier seasons only and each target season's observed climate (not a
  forecast), the December–February SPEI + heat model (v1) lowers total RMSE
  from 32.4 to 28.6. The 2021/22 season explains the gain: leaving it out,
  the aggregate RMSE is 27.1 for the no-climate baseline and 28.2 for v1
  (`results/v4/validacion_expansiva.csv`), although v1 wins in 6 of those 10
  seasons and the aggregate loss comes from the first two target seasons:
  without 2014/15, 2015/16 and 2021/22 the RMSE is 24.7 for v1 and 29.1 for
  the baseline. 2021/22 contributes 124% of the
  net reduction in squared errors (`results/sensibilidad/v4_contribucion_por_campania.csv`).
  The cuts are retrospective: the SPEI, soil-moisture and NDVI baselines use
  information later than some target seasons (see Limits).
- **Measurement break.** The 2021/22 census campaign accounts for the net
  retrospective prediction gain. The pooled December–February slope is 16.0
  [4.5; 27.4] when that campaign alone is omitted. 2021/22 is also a
  break in the MAG series (see Limits).

### Departmental breakdown of the MAG series: detail (2026-11-29)

**Transitions.** In seven of 17 transitions,
the yield ratios across the 12–16 departments with positive observations in
both campaigns had a relative range below 1%
(`results/sensibilidad/mag_asignacion.csv`): 2009/10→2010/11 (12 departments,
ratio 1.0605–1.0605); 2014/15→2015/16 (13 departments, ratio 1.0868–1.0868);
2015/16→2016/17 (13 departments, ratio 1.1401–1.1401); 2016/17→2017/18 (13
departments, ratio 1.0088–1.0156); 2017/18→2018/19 (13 departments, ratio
0.7594–0.7647); 2021/22→2022/23 (16 departments, ratio 1.9150–1.9169);
2022/23→2023/24 (16 departments, ratio 1.0745–1.0760). Two transitions agreed
to numerical precision (2009/10→2010/11 and 2015/16→2016/17). The pattern is
consistent with proportional allocation or projection; the source does not
establish the cause. Area ratios meet the same screen in 8 transitions,
including 2011/12→2012/13, where the yield ratios do not. In two further yield
transitions most departments move together although the full range exceeds 1%:
2010/11→2011/12 (10 of 11 departments within 1% of the median, relative range
0.076% among them; outside: PY-09); 2011/12→2012/13 (11 of 13 departments
within 1% of the median, relative range 0.353% among them; outside: PY-16,
PY-17). The diagnostic exports these departments and their dispersion
(`deptos_dentro_1pct_ids`, `dispersion_dentro_1pct`) and the yield-only,
area-only, joint and union marks of every transition.

**Consequence for identification.** A common factor in yield implies a common
change in log yield. In a growth regression, transition fixed effects absorb
that common change. In the levels model, repeated spatial patterns can still
influence the fitted slope and its uncertainty; department-specific linear
trends cannot generally absorb arbitrary common campaign shocks. In these
transitions the panel holds little independent information on changes in
relative departmental yields. Proportional allocation
of a national total would preserve the national change, but the pooled model
uses both variation common to all departments across seasons and residual
departmental variation, so preserving the national aggregate does not
guarantee preserving the pooled slope or its uncertainty; if the national total of those seasons was itself projected
rather than measured, the pooled variation in those seasons is also affected,
and the source does not say which of the two happened.

**Sample sensitivities**
(`results/sensibilidad/asignacion_mag_reestimacion.csv`,
`results/sensibilidad/asignacion_mag_variantes.csv`,
`src/sensibilidad_asignacion_mag.R`). Under the 1% screen, the pooled
December–February slope falls from 17.9 [8.9; 26.8] to 10.1 [−6.4; 26.5]. The
latter interval includes zero. Under the strict screen the pooled slope is
17.3 [8.8; 25.9]. The November–January pooled estimate under the 1% screen is
19.9 [4.8; 35.0]. The 1% screen drops 96 of 240 observations and seven entire
campaigns (n = 144, G = 11), so the change combines the measurement screen
with a change in drought exposure, leverage and sample size; with season fixed
effects it gives 0.4 [−7.9; 8.7]. That supports "no detectable differential
losses" only as a reading conditional on the official yields of the seasons
kept: the interval admits differential losses of relevant size, and the screen
selects on the dispersion of the outcome itself. Dropping the origin season of
each marked transition instead (`results/sensibilidad/asignacion_mag_origen.csv`;
it removes 2021/22 entirely; n = 144, G = 11), the pooled slope is 14.63
[−2.61; 31.86] for December–February and 16.75 [−3.57; 37.08] for
November–January. Partial allocation: excluding the marked
transitions and, in the nearly allocated ones, only the departments that move
together (117 observations excluded, n = 123, G = 11), the pooled slope is 4.3
[−11.6; 20.1], and 1.5 [−10.8; 13.9] with season fixed effects. Union of the
yield and area marks (109 observations excluded, n = 131, G = 10): 11.2 [−4.7;
27.2], and 2.3 [−7.6; 12.2] with season fixed effects. Every marked yield
transition is also marked in area, so the joint mark gives the yield-only
result and the union gives the area-only result. The screen removes seven whole seasons (2010/11, 2015/16, 2016/17, 2017/18,
2018/19, 2022/23, 2023/24); of the six transitions with the largest
nationwide change (median department ratio) it removes only the 2022/23
rebound. The screened pooled slope is about half the full-panel one; marginal
intervals do not test the difference between nested slopes, and the
data cannot tell a loss of precision from a weaker association.

**Adjacent-season differences** (`results/sensibilidad/mag_diferencias.csv`; a
different estimand from the levels slopes). Regressing the change in 100 × log
yield between adjacent campaigns on the changes in the same drought, wetness
and heat regressors, with department and transition fixed effects, an exact
common growth factor enters the transition intercept. It is not a clean test
of differential yield growth: in the marked transitions the change in log
yield is (nearly) the same in every department and the transition effects
absorb that common component; dropping those pairs changes the
residualisation, so attenuation is not guaranteed. The drought slope is −1.53
[−6.40; 3.34] for December–February and 2.61 [−2.91; 8.13] for
November–January (223 adjacent pairs, 17 transitions); both intervals include
zero. Without the pairs whose destination the 1% screen drops
(`results/sensibilidad/mag_diferencias_exclusion.csv`; 127 pairs, 10
transitions) the slopes are −6.11 [−14.87; 2.65] and 6.79 [−2.13; 15.70].
Dropping also the two nearly allocated transitions (103 pairs, 8 transitions),
the December–February slope is −10.55 [−19.78; −1.31], of the opposite sign to
the levels slope; with a t(7) critical value its interval is [−21.69; 0.59]
and includes zero; November–January gives 1.88 [−4.27; 8.03]. The differences
estimates are fragile to which pairs are kept. Neither approach resolves
measurement error in relative departmental yields.

## Question

How strongly are drought and extreme heat in the critical window of the main
(zafra) soybean season associated with departmental yields in Paraguay? And
does that association, with coefficients estimated only on earlier seasons,
reduce the error of a retrospective prediction of later seasons, given the
climate observed during those seasons?

## Data

Department–season panel, 2007/08–2024/25: 240 department–seasons, 16
departments, 18 seasons (`results/v3/muestra.csv`, `results/v3/contabilidad.csv`).
All four inputs are public. They are distributed here as row filters of the
author's long-format files (`data/derived/`, checksums and filters in
`data/MANIFEST.csv`, licences in [../../DATA_SOURCES.md](../../DATA_SOURCES.md)):

- soybean yield and harvested area by department, MAG–DCEA. Two overlapping
  workbooks repeat 2020/21–2024/25; copies are collapsed only when their
  values agree to six decimals, and the script stops otherwise (170 copies,
  identical in the distributed files);
- SPEI-3 by department, computed by the author from CHIRPS v3.0 rainfall and
  Hargreaves evapotranspiration with ERA5-Land temperatures (log-logistic,
  reference period 1991–2020);
- days with maximum temperature ≥ 35 °C and soil moisture (7–28 and 28–100 cm)
  by department, aggregated from ERA5-Land;
- MODIS NDVI by department (November–January mean), standardised by
  department over the 2000/01–2019/20 seasons (harvest years 2001–2020).

The sample is built ex post: department–seasons with positive area and yield
and complete covariates, including the April SPEI used by one sensitivity, so
that all specifications share the same sample.

The code that builds these department aggregates from the raw rasters is not
part of this release, so the climate exposures (SPEI-3, heat days, soil
moisture, NDVI) cannot be rebuilt or audited from source: the exact CHIRPS
files, ERA5-Land and AppEEARS requests, department geometry and weights, mask
and the order of thresholding and spatial averaging are not documented here.
The heat-day series has fractional values (spatial averages of daily counts).
`data/MANIFEST.csv` establishes only the integrity of the distributed filters.

## Method

The main equation, fixed before estimation (`docs/es/ESPECIFICACION_10R.md`):

`100·log(yield_dc) = α_d + τ_d·c + β_D·min(SPEI_dc, 0) + β_W·max(SPEI_dc, 0) + β_K·HeatDays_dc + ε_dc`

It includes department fixed effects and department-specific linear trends,
and no season effects. Drought is largely common to the whole country, so
season effects would absorb a substantial part of the variation of interest.
The price is that the pooled slope combines variation common to all
departments across the 18 seasons with residual departmental variation, and
omitted nationwide shocks that coincide with drought can contaminate β_D: the
coefficients are associations, not causal effects. With season fixed effects,
so that only variation across departments within a season is used, the
December–February drought coefficient falls from 17.9 to 5.7 [−2.0; 13.4]
(`results/sensibilidad/efectos_fijos_campania.csv`; first reported as R2 in
`docs/es/RESULTADOS_10R.md`). The fall shows that the estimate is sensitive to
season effects; it does not apportion the association between the two sources
of variation, and that interval admits both zero and associations of relevant
size. Standard errors are Driscoll–Kraay by season (one
lag, small-sample factor G/(G−1), normal critical value 1.96). With G = 18
seasons these intervals are only approximate, and all p-values below are
exploratory. As a small-G sensitivity, `results/sensibilidad/` also reports
intervals with the Student t critical value with G − 1 = 17 degrees of
freedom: [8.2; 27.5] for the pooled December–February slope and [−2.6; 14.0]
with season fixed effects. A wild bootstrap by season was not run.

Two climate windows are compared: December–February (SPEI-3 of February,
called `v1`) and November–January (SPEI-3 of January, `v3`, assumed to cover
flowering and grain fill given the planting and harvest dates of the USDA FAS
crop calendar; the calendar documents planting and harvest, not crop stages).
December–February was kept as the main window by the written rule of
`docs/es/ESPECIFICACION_10R_v3.md`, which compared the two windows on
leave-one-season-out prediction error, a retrospective comparison. There is
also an NDVI reference model. NDVI is not an exogenous shock: it measures
damage already done. Each step was specified in writing before it was run,
including its reading rules (`docs/es/ESPECIFICACION_10R*.md`). They were
written in sequence, though, each after seeing the results of the previous
one. The full record is kept: v1 and a threshold variant v2 (`docs/es/RESULTADOS_10R*.md`).

Out-of-sample checks:

1. **Leave one season out** (v3): estimate without season *c*, predict *c*.
   This uses later seasons for training.
2. **Expanding window** (v4): for each target season from 2014/15 to
   2024/25, estimate the coefficients on earlier seasons only, then predict
   the target season with its own observed climate (February SPEI,
   December–February heat days). This is a retrospective evaluation
   conditional on in-season climate, not a forecast made before the season.
   Departments with at least three training seasons are predicted: 11 target
   seasons and 148 department–seasons. The pre-specified reading rules are
   two: "lower RMSE" if its total RMSE is below that of the no-climate
   baseline (fixed effects and trends), and "meets the win threshold" if it
   also wins in at least 9 of the 11 seasons. Under an independent-binomial
   assumption, 9 of 11 corresponds to a two-sided p of about 0.065; seasons
   and overlapping training windows are not independent, so this is a
   reference, not a test.

## Results

Coefficients in 100 × log yield per unit of the negative part of the index
(`results/v3/coeficientes.csv`):

| Specification | Drought β_D | 95% interval | Heat (per day) |
|---|---:|---|---:|
| December–February SPEI-3 (v1) | 17.9 | [8.9; 26.8] | −0.42 [−1.15; 0.31] |
| November–January SPEI-3 (v3) | 15.2 | [5.9; 24.5] | −0.77 [−1.84; 0.30] |
| November–January, estimated without 2021/22 | 10.8 | [−5.5; 27.1] | −0.29 [−1.20; 0.62] |
| Soil moisture instead of SPEI (per SD below zero) | 6.5 | [−5.1; 18.1] | −1.05 [−2.64; 0.53] |
| NDVI reference (per SD below zero) | 21.0 | [13.8; 28.3] | — |

- The drought coefficient is of similar size in both windows. Estimated
  without the extreme 2021/22 season, the November–January coefficient is
  smaller and its interval includes zero. For December–February it is 16.0
  [4.5; 27.4] without 2021/22 and 12.3 [−0.4; 24.9] without 2023/24, the only
  one of the 18 pooled single-season deletions whose interval includes zero.
  The pooled slope is 7.44 [1.65; 13.22] without the three drought episodes,
  and with season fixed effects no single-season deletion gives an interval
  that excludes zero except dropping 2024/25
  (`results/sensibilidad/eliminacion_campania.csv`).
- In this table the heat-day coefficient is negative in every specification
  and none of its intervals excludes zero. Weighting by the previous season's
  area (R1 of the v1 record), the heat interval excludes zero, −0.84 [−1.52;
  −0.17], with drought 18.5 [8.1; 28.8]. R1, R2 and R4 of the v1 record are
  reproduced from the published panel in `results/sensibilidad/robustez_v1.csv`;
  R3 (SPEI-6 of March) needs a series that is not distributed and is not
  reproduced here.
- Leave one season out (`results/v3/validacion_dejar_campania_fuera.csv`):
  the RMSE is 34.1 for the baseline, 28.6 for December–February, 31.7 for
  November–January and 29.3 for NDVI. Under the pre-specified rule,
  November–January does not replace December–February
  (`results/v3/decision.csv`).
  RMSEs are in units of 100 × log yield.
- **Expanding window** (`results/v4/comparacion_base.csv`,
  `results/v4/validacion_expansiva.csv`):

| Model | Total RMSE | Wins vs baseline | Sign-test p | Lower RMSE | Meets win threshold |
|---|---:|---:|---:|---|---|
| Baseline (fixed effects + trends) | 32.4 | — | — | — | — |
| December–February SPEI + heat (v1) | 28.6 | 7 of 11 | 0.55 | yes | no |
| November–January SPEI + heat (v3) | 34.6 | 3 of 11 | 0.23 | no | no |
| November–January NDVI | 32.5 | 3 of 11 | 0.23 | no | no |

  The lower total RMSE of v1 comes from one season. In 2021/22 its RMSE is
  32.4, against 66.0 for the baseline. **Leaving 2021/22 out of the
  evaluation** (without re-estimating), the pooled RMSE over the other 135
  department–seasons is 27.1 for the baseline and 28.2 for v1 (34.7 for v3,
  32.0 for NDVI), so outside that season v1 does not beat the baseline
  (computed from the per-season RMSEs and counts in
  `results/v4/validacion_expansiva.csv`). In 2021/22, production of the 13
  evaluated departments (observed area × exp of the predicted log yield; the
  2021/22 panel has 16) is over-predicted by 111% by the baseline and by
  22.5% by v1. In 2014/15 and 2015/16, the first target seasons, only seven
  or eight seasons are available for training. There v1 is much worse than
  the baseline (RMSE 42.6 vs 18.0 and 36.3 vs 13.0) and over-predicts
  production of the evaluated departments by 59% and 45%.

  **The two objectives rank the models differently**
  (`results/sensibilidad/v4_resumen_objetivos.csv`,
  `results/sensibilidad/v4_contribucion_por_campania.csv`). On log-yield RMSE,
  v1 is first (28.6 vs 32.4 for the baseline), and 2021/22 contributes 124% of
  its net reduction in squared errors. On the production error of the
  evaluated departments, the median absolute error across the 11 seasons is
  11.3% for v1 and 7.7% for the baseline (5.3% for v3). This production
  error is conditional on the observed harvested area: only yield is
  predicted, and area is taken as known. There is no formal
  per-season test of the RMSE differences, and one of the seven v1 wins is
  marginal: 2017/18, RMSE 7.909 vs 7.937.

**Reading.** Conditional on the climate observed during the season, and with
coefficients from earlier seasons only, the December–February SPEI + heat
model (v1) had a lower log-yield error than the baseline in 2021/22 (RMSE 32.4
vs 66.0). 2021/22 is a single season, and it coincides with a break in the MAG
series; it is not evidence of a general improvement: outside it, the
aggregate RMSE favours the baseline (27.1 vs 28.2), although v1 wins in 6 of
those 10 seasons and the aggregate loss comes from the first two target
seasons (24.7 vs 29.1 without 2014/15, 2015/16 and 2021/22); across all 11
seasons its median production error is larger than the baseline's (11.3% vs
7.7%), and with a short training sample it can add large errors. Because the target season's own climate is used, this is not an
early-warning or pre-season forecast. Leave one season out suggested that
NDVI predicts almost as well as the best climate model; that result does not
survive training on earlier seasons only.

`results/v3/perdida_implicita_por_campania.csv` holds an in-sample
by-product: an in-sample counterfactual adjustment of observed production,
season by season, to SPEI equal to zero and heat days at their departmental
mean, with delta-method intervals that propagate only the coefficient
uncertainty of this model. Positive values are tonnes that the model
attributes to observed climate. The code computes
`Σ area × yield / 1000 × (exp(−effect/100) − 1)` (`src/sequia_soja_v3.R`,
lines 117–118): area is in hectares and yield in kg/ha, so the division by
1000 converts kilograms to tonnes. The v1 specification wrote the
factor as `1 − exp(−effect/100)`, with the opposite sign (see
`CHANGELOG.md` at the repository root). The adjustment was not validated against independent loss
data and is not an estimate of physical losses or of an exogenous shock: it
reaches 4.06 million tonnes (78% of observed production) in 2021/22, and
22.5% of observed production in 2013/14, a season with a high harvest.

## Limits

- Only 18 seasons. Without 2021/22 the pooled December–February slope is
  still 16.0 [4.5; 27.4], an interval that excludes zero. Without 2023/24 it is
  12.3 [−0.4; 24.9], the only one of the 18 single-season deletions whose
  interval includes zero. What depends on 2021/22 is the retrospective
  prediction gain and the November–January window (10.8 [−5.5; 27.1] without
  it). Eleven target seasons are too few to separate the models precisely.
- This is not real time. The expanding window uses the target season's own
  in-season climate. SPEI is calibrated on 1991–2020, soil moisture is
  standardised on the 1990/91–2019/20 seasons and NDVI on the 2000/01–2019/20
  seasons, so later information enters all three. Yields are the current MAG
  revision, not the vintages available at the time.
- MAG does not separate the main and second (zafriña) soybean crops by
  season; the window refers to the main crop.
- **Measurement break in the MAG series in 2021/22** (verified in
  `data/derived/mag_soy_department.csv` and `results/v3/panel_estimacion.csv`).
  The publisher marks 2021/22, like 2007/08, as "Datos del Censo" (census
  data). PY-12 and PY-15 enter the panel in 2021/22 and PY-03 re-enters (it
  appears in 2009/10–2010/11 with about 1.1 ha). In 2019/20 the area of PY-16
  jumps from 5,035 to 25,000 ha and that of PY-17 from 362 to 5,000 ha. The
  main estimates are not weighted by area. The 2021/22 census campaign, which
  accounts for the net retrospective prediction gain, therefore coincides with
  a change in how the data were collected, and the two cannot be separated with
  this panel.
- The climate exposures cannot be rebuilt from source with this release (see
  Data).
- Future work, not done here: a phenological drought index from daily
  CHIRPS/ERA5-Land, with the window anchored to sowing dates, estimated with
  season fixed effects, weighted by area and with randomisation inference.
- No season effects in the main equation. Omitted nationwide shocks that
  coincide with drought can contaminate its coefficient; with season effects the drought
  coefficient is much smaller and its interval admits both zero and
  associations of relevant size.
- The design was refined in four steps (v1–v4), each specified before it was
  run but after seeing the previous results. The expanding-window test (v4)
  was added because the leave-one-out check used future seasons.
- Validation is by the author, plus a
  computational re-implementation in Python (`src/verify_independent.py`),
  written from the specifications without reading the R code. It rebuilds the
  panel, re-estimates OLS and checks the aggregate v4 metrics; it does not
  cover individual predictions, the Driscoll–Kraay inference or the implied
  adjustment.

## Relation to other work

Project 42 of this repository,
[index insurance for Paraguayan soybean](../42-agri-index-insurance/)
(v1.0.0 in its original repository,
[paraguay-agri-index-insurance](https://github.com/Juan-Gonzalez-M/paraguay-agri-index-insurance)),
uses related public sources (MAG yields, CHIRPS rainfall, MODIS NDVI) for a
different question: the design of hypothetical parametric contracts. The two
analyses use different samples, indices and estimators, and their numbers
are not interchangeable. Each project keeps its own copy of the MAG data.

## Reproduce

Requirements: R with base packages only (tested with R 4.5.1 on macOS) and
Python 3 with NumPy for the Python re-implementation (tested with Python 3.9.6
and NumPy 2.0.2). Optional, only for the Research Brief and slides (`paper/build.sh`):
pandas, matplotlib, latexmk and a TeX distribution with Beamer; the virtual
environment below does not install them (`python3 -m pip install pandas
matplotlib` adds the Python part). The scripts run Python with `-I`, which ignores the user
site-packages, so a `pip install --user numpy` is not seen. Install NumPy in a
virtual environment and activate it before running:

```sh
python3 -m venv .venv && . .venv/bin/activate
python3 -m pip install numpy==2.0.2
```

Then:

```sh
sh run_all.sh results/_runs/check
python3 src/check_parity.py --release results/_runs/check results
```

`run_all.sh` checks `data/derived/` against `data/MANIFEST.csv`, runs v3 and
v4 unchanged (`src/sequia_soja_v3.R`, `src/ventana_expansiva_v4.R`), runs
the release sensitivities (`src/sensibilidad_campania.R`, written for this
release and not part of the research record: pooled vs season fixed effects,
season deletion, R1/R2/R4 of v1, t17 intervals and the two objectives of the
v4 comparison; it re-runs v3 in a temporary folder and stops unless it
reproduces the published panel and coefficients), runs the MAG
common-factor diagnostic and re-estimation (`src/diagnostico_asignacion_mag.R`,
`src/sensibilidad_asignacion_mag.R`, also written for this release; the
second re-runs v3 with the same check, validates the diagnostic and re-runs it
on the same MAG input, and adds the partial-allocation, area, joint and union
sensitivities and the adjacent-season differences regression), and runs the Python
re-implementation. Each step stops the run if it fails and
shows the tail of its log. The expanding-window script re-runs v3 within the same run
and stops if it does not reproduce the four total leave-one-out
RMSEs of v3 within 1e-8. Each step takes about a second. A last, optional
step builds the Research Brief and slides (`paper/build.sh`) from the published
`results/`, not from the new run; it is skipped without latexmk, pandas or
matplotlib and a failure there does not make the run fail.

**Parity with the original runs.** The original runs used the long-format
files; this release uses the row filters in `data/derived/`. Run from the
filters, the 18 CSV outputs are byte-identical to those of the original runs
of 2026-09-29 (v3) and 2026-10-04 (v4): `results/PARITY.json`, checked on
2026-11-29 against the current `data/derived/`. The 11 CSV files in
`results/sensibilidad/` postdate the original runs; `check_parity.py`
compares them in three groups (the five release sensitivities, the four
MAG common-factor files and two later MAG files). Against the original runs a group may be absent on
one side and is then listed as unpaired; with `--release`, the comparison of a
fresh run with `results/`, every group, the MAG group included, must be present
on both sides. The ERA5-Land
file later gained two variables that this analysis does not use. Without
them, it has exactly the SHA-256 recorded by the original runs
(`src/build_derived.py` checks this before writing).

## Files

- `src/`: the two analysis scripts, unchanged from the research record (their
  SHA-256 match the original runs); `sensibilidad_campania.R` (release
  sensitivities, new); `diagnostico_asignacion_mag.R` and
  `sensibilidad_asignacion_mag.R` (MAG common-factor transitions, new); `build_derived.py` (provenance of the
  filters, not needed to reproduce); `check_manifest.py`, `check_parity.py`,
  `verify_independent.py`.
- `data/derived/`: the four input filters; `data/MANIFEST.csv`.
- `results/v3/`, `results/v4/`: outputs of the original runs as regenerated
  here. `results/sensibilidad/`: release sensitivities and MAG common-factor
  diagnostic, sample sensitivities and differences regression (2026-11-29). The
  R scripts' own figures and run logs are not included; they are regenerated.
- `paper/`: Research Brief (`note.tex`, `note.pdf`), its figures
  (`figures/`), `make_numbers.py` and `make_figures.py`, which write every
  number and figure from `results/`, `build.sh` and the style files.
- `slides/`: slides (`slides.tex`, `slides.pdf`), built by `paper/build.sh`
  from the same numbers and figures.
- `docs/es/`: Spanish research record. It holds the specifications, each
  written before its run, and the results of v1–v4. Paths in those files
  (`data/clima/…`) and run identifiers refer to the author's research tree
  and are kept as provenance.
