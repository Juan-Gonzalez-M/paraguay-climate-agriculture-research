# 42 — Rain, Vegetation, or Both? What a Backtest of Parametric Index Contracts Can Distinguish for Paraguayan Soybean

> **Project 42 of [paraguay-climate-agriculture-research](../../): preliminary
> research in progress.** Since 2026-11-29 this project lives in the theme
> repository; v1.0.0 remains in its original repository,
> [paraguay-agri-index-insurance](https://github.com/Juan-Gonzalez-M/paraguay-agri-index-insurance).
> Commands below run from this folder.

How much soybean loss would a simple parametric (index) insurance contract
leave uncovered in Paraguay, and does it matter whether the index is rainfall,
vegetation, or both? This retrospective backtest compares three hypothetical
contracts on departmental data for 2007/08–2024/25. The main design
choices were written in an analysis document dated 2026-10-11. Among the
saved versions that the author keeps, one from that day is earlier than the
first stored run that produced evaluation results. The support rule and the
rule that selects a single MAG release are not in that saved version; they
appear in the version last saved later the same day, after the first stored
run with evaluation results, and the stored outputs compared across complete
runs (summary metrics, department support and evaluation panel) are identical. These records date saved versions and outputs, not decisions
or which results had been seen. The document does not settle the pooled
reading of the trigger, and the diagnostics were added after the results.
These records are the author's own, carry no external timestamp and are not
in this repository, so the sequence cannot be verified from it (details and an
English translation in `docs/methodology.md`). Separately, the
training budget is fixed at 10 for every contract, and all thresholds,
normalizations, payout scales and trends are calibrated on the training
seasons only.

**The result is methodological, not a positive finding for any contract.**
It is a backtest against the published MAG departmental yield series **as
constructed**. In 5 of the 9 evaluation seasons the departmental yields are
reached by chains of almost common factors from an earlier season (2018/19
from 2014/15, a training season), so their relative pattern largely
reproduces that of the anchor season; this is a diagnostic of this study,
consistent with proportional allocation or projection by
the publisher. The MAG's statistical summary for 2013/14 (MAG–DCEA,
*Síntesis Estadística 2013/2014*, p. 5) states that the departmental
breakdown was set from weights of the 2008 National Agricultural Census
(CAN 2008); that this produces the common factors is our reading. The nominal advantage of the combined contract over the
rainfall contract comes mostly from such seasons (59%), and the rest from a single one, 2024/25,
whose figures the publisher bases on a farm survey. With this series, in this sample and with
this loss measure, an evaluation of these contracts cannot tell them apart with confidence. The contribution
is the diagnosis of the series and a reproducible evaluation framework (see
"What drives the result" below).

- **Rainfall:** CHIRPS v3.0 precipitation, December–February.
- **Vegetation:** MODIS MOD13A3 NDVI, November–January.
- **Combined:** half the payout on each of the two triggers.

Each signal is standardized by department; a contract pays when the signal
falls in the bottom third of the training distribution, and is scaled so that
it costs the same on average (10% of a unit sum insured per department-season)
in the training sample (2007/08–2015/16). The written contract fixes the 1/3
training quantile but not whether it is pooled across departments or
department-specific; the code uses one pooled threshold per signal, a choice
documented in Part B of `docs/methodology.md` that has no external
timestamp. Losses are shortfalls from a departmental
yield trend. Everything is then evaluated, without recalibration, on
2016/17–2024/25.

## Nominal result (linear-trend loss benchmark)

Read these figures with the diagnostics below: two of the three
seasons that separate the contracts largely reproduce an earlier season's
departmental pattern, and the third is a single season based on a survey. Bad
seasons are those with an area-weighted mean loss of at least 10%:
2018/19, 2021/22, 2022/23 and 2024/25 (44 department-seasons, 11 departments).

| Bad seasons | No cover | Rain | NDVI | Combined |
|---|---:|---:|---:|---:|
| Mean uncovered loss (% of sum insured) | 23.10 | 11.46 | 12.74 | **10.69** |
| Share of tail loss left uncovered (loss ≥ 20%) | 100 | 49.9 | **45.2** | 46.8 |
| RMSE of payout minus loss | 29.81 | 21.98 | 18.45 | **17.45** |
| Payouts in department-seasons without loss (total) | 0 | 180 | **30** | 105 |

**Size of the difference.** On the primary metric Combined beats
Rain by **0.77 percentage points of the sum insured** (10.69 against
11.46), an unweighted mean across the 44 bad department-seasons. The
evaluation is retrospective (current archive versions of CHIRPS and MODIS,
whose availability at settlement is not verified; the NDVI averages over all
land cover, with no crop mask) and no formal inference was attempted
(Research Brief, Section "Limits").

Combined has the lowest mean uncovered loss in bad seasons, the
pre-specified primary criterion, but it does **not** dominate: NDVI leaves a
smaller share of the tail uncovered, an order that flips if one loss of
19.993% (PY-07, 2022/23) is rounded into the tail (Combined then 46.3%).
Within bad seasons NDVI also pays least when there is no loss (30 against
105 for Combined and 180 for Rain), but
over all 99 evaluation department-seasons it pays the most without loss (330
against 285 and 240). Every contract leaves 45–50% of the tail loss
uncovered.

**Excluding 2021/22 (pre-specified, descriptive).** All three contracts paid
the maximum to every department in 2021/22, so dropping it cannot change the
ranking; it is not a robustness test. On the remaining three bad seasons the
means are Combined 7.82, Rain 8.85, NDVI 10.56 (15.27 without cover).

## What drives the result (post-hoc diagnostics)

These checks were added after an external review; they are not part of the
pre-specified contract.

- **Mechanical gain.** The combined payout is the average of the two
  single-index payouts and uncovered loss is convex in the payout, so by
  Jensen's inequality Combined can never do worse than the
  average of the two single contracts (0 violations). In bad seasons this
  averaging gain is 1.41 points against a gap of 1.28 between the single
  contracts; the empirical content is the 0.77-point margin over the better
  single contract.
- **Loss benchmark.** Payouts and the 10% threshold fixed, only the
  counterfactual yield changes:

  | Loss benchmark (training data only) | Bad seasons | Rain | NDVI | Combined |
  |---|---|---:|---:|---:|
  | Linear trend (pre-specified) | 2018/19, 2021/22, 2022/23, 2024/25 | 11.46 | 12.74 | 10.69 |
  | Training mean | 2021/22 | 7.23 | 7.23 | 7.23 |
  | Mean of last 5 training seasons | 2021/22 | 8.02 | 8.02 | 8.02 |
  | Training median | 2018/19, 2021/22 | 8.67 | 8.82 | 7.99 |
  | Linear trend without the publisher's drought seasons | 2018/19, 2021/22 | 11.26 | 12.46 | 10.72 |

  With either flat mean (training mean or mean of the last five training
  seasons) only 2021/22 is bad and the three contracts tie; the tie reflects
  that reclassification. The training median is also flat but keeps 2018/19
  as bad as well. Holding the four original bad seasons
  fixed and changing only the loss measure
  (`results/tables/sensitivity_loss_benchmark_fixed_seasons.csv`), the order
  moves: with the training mean NDVI leaves 2.47, Combined 2.55 and Rain
  3.84; NDVI also leads under the five-season mean (2.62, 2.76, 4.02) and
  the median (4.41, 4.54, 5.90), Combined leads under the drought-free trend
  (6.64, NDVI 7.58, Rain 7.93), and Rain is last under every alternative.
- **Area weighting.** Weighted by harvested area (linear trend, bad seasons):
  Combined 12.32, NDVI 13.55, Rain 13.72, against 24.60 without cover;
  NDVI moves ahead of Rain. The bad-season classification itself uses
  published areas as weights, and the area series shows the same
  construction pattern (8 area transitions with a common factor); a
  classification by simple means was not computed.
- **Construction of the MAG series.** From 2017/18 to 2018/19 the yields of
  all 13 departments with published data in both seasons (including
  departments outside the sample) change by between −24.1% and −23.5%; from
  2021/22 to 2022/23 those of all 16 by between +91.5% and +91.7%. These two
  seasons account for 59% of Combined's margin over Rain, 2024/25 (every
  cell marked "(1)": based on the 2025 National Agricultural Survey for the
  Eastern Region, according to another edition of the series; see
  `DATA_SOURCES.md`) for 41%, and 2021/22
  for nothing.
- **Cumulative chains.** Consecutive common-factor transitions accumulate:
  2018/19 is reached by four consecutive flagged transitions (yield and
  area) from 2014/15, a training season. Across the 11 sample departments
  the ratio of 2018/19 to 2014/15 yields has a relative range of 0.061%
  (1.29% for areas), so the 2018/19 losses almost entirely reflect the
  2014/15 pattern against trends fitted on those years. Likewise 2023/24 is
  the 2021/22 pattern times almost one factor (0.004%). Only 2019/20,
  2020/21, 2021/22 and 2024/25 are their own anchors; among the bad seasons
  where the contracts differ, only 2024/25, based on a survey, is.
- **Census marks.** All 34 yield and area cells of 2007/08 and 2021/22 carry
  the publisher mark "Datos del Censo 2007/08, 2021/22" (census data;
  column `flag` of `data/derived/mag_soy_department.csv`). 2021/22 is the
  only evaluation campaign with census-marked data, and there the contracts
  tie. Hence **59% of Combined's margin over Rain comes from two seasons
  reached by a common factor, and the other 41% from a single season based on
  a survey**. Only 2019/20 and 2020/21 carry neither a publisher mark nor a
  common-factor transition detected by this study, and neither is bad (2019/20 has an
  empty yield cell for PY-03, outside the sample because of its incomplete
  history). Every 2022/23
  yield is the 2021/22 yield times almost the same factor, so the relative
  yield pattern is carried over; the loss map, recalculated against each
  department's trend and truncated at zero, persists only in part
  (cross-department correlation of the losses 0.63); that season supplies 47% of the margin.
  The pattern is consistent with intercensal figures projected from a census
  anchor or allocated from a national total; the files do not establish how
  the numbers were produced. The MAG's statistical summary for 2013/14
  (MAG–DCEA, *Síntesis Estadística 2013/2014*, p. 5) states that the
  departmental breakdown was set from weights obtained from the 2008
  National Agricultural Census (CAN 2008); that fixed census weights produce
  the common-factor transitions is our reading, since the document does not
  describe the calculation, and no published description of the method
  after 2021/22 was found.
- **Training years and tolerance.** With the 1% tolerance, 2 of the 8
  transitions into training seasons and 5 of the 9 evaluation seasons are
  reached by a common factor; with 2% the training count is 3 (2010/11 to
  2011/12, the drought, has a 1.40% range), and 5% adds none. That nearly
  proportional cut sits at the centre of the training seasons: excluding
  each season separately from the full training sample, it shifts the level
  of the linear trends, and the steepening comes from 2008/09. The
  construction enters the yield trends directly and reaches the rainfall and
  NDVI normalizations and triggers only through the support rule that fixes
  the sample. No benchmark here avoids the constructed training years.
- **Sign test (illustration).** Combined beats Rain in all 3 bad seasons
  where they differ; an exact one-sided sign test gives p = 0.125, the
  smallest attainable with three seasons. With three seasons and plausible
  dependence between campaigns, it is illustrative only.

With nine evaluation seasons, four of them bad, this sample cannot
discriminate between these contracts under this loss measure.

Sources of these numbers: `results/tables/metrics_summary.csv`,
`results/tables/sensitivity_excl_2021_22.csv`,
`results/tables/sensitivity_loss_benchmark.csv`,
`results/tables/sensitivity_loss_benchmark_fixed_seasons.csv`,
`results/tables/mag_allocation_diagnostics.csv` and
`results/tables/mag_allocation_advantage.csv`; census marks, the cumulative chains, the loss
correlation, the tolerance counts and the sign test are computed by
`paper/make_numbers.R` from those tables, `results/tables/evaluation_panel.csv`
and `data/derived/mag_soy_department.csv` (macros in `paper/numbers.tex`). The Research Brief and slides generate
reported result tables and numerical summaries from the results CSVs. The
generator also encodes fixed design constants.

- Research Brief (10 pages): [`paper/note.pdf`](paper/note.pdf)
- Slides (14 pages, appendix included): [`slides/slides.pdf`](slides/slides.pdf)
- Methodology, including an English translation of the dated analysis
  contract: [`docs/methodology.md`](docs/methodology.md)

These are hypothetical contracts on departmental aggregates: not a product,
pricing or policy recommendation. The views expressed are those of the author and do not necessarily reflect those of the Central Bank of Paraguay.

## Validation of the departmental series (in progress)

The weak point of the backtest is its yield series. In 7 of 17 transitions,
the departmental yields of the Ministerio de Agricultura y Ganadería (MAG)
move by almost the same factor. A backtest on such data cannot rank
contracts, and it cannot show that the ranking would change with measured
departmental yields. The validation addresses this in three
steps fixed in a protocol dated by the author, with no external timestamp; the protocol, its deviations, code and results are in
[`validation/`](validation/).

- **Reconstruction of the MAG breakdown (primary).** Each season's
  departmental area and production are checked against the departmental
  shares of earlier seasons, within the rounding of the published cells. The
  pre-specified verdict is mixed. The first of the 18 seasons, 2007/08, is the reference. Four reproduce an earlier
  season's shares exactly, five show departmental variation of their own, and
  one is partial: in the 2008/09 drought, production follows the 2007/08
  shares and area does not. Seven are indeterminate, six of them very close
  to an exact reproduction. Two of the nine evaluation seasons are exact
  reproductions. Production is rebuilt here as yield times area and the
  rounding is inferred from the derived file, so "exact" means within that
  tolerance; with twice the tolerance the counts are six of 18 and four of
  nine, and the verdict is still mixed.
- **Concordance with Brazilian border municipalities.** Local yield
  deviations in the MAG departments are compared with those of neighbouring
  Brazilian microregions in the IBGE municipal crop survey (Produção Agrícola
  Municipal, PAM). The calibration check of the test failed, so this step is
  descriptive only. The Brazilian series shows no common-factor pattern, and
  the concordance rests mostly on the 2021/22 season.
- **Cost of choosing a contract on allocated yields.** This step, not yet
  run, would rank the contracts on Brazilian area yields measured
  municipality by municipality and again on an allocated version of the same
  yields, and then measure the uncovered loss of the contract chosen with the
  allocated data. It needs climate indices for the Brazilian municipalities.

Until the third step is run, the conclusion above stands: the result is
methodological, and the series cannot tell the contracts apart with
confidence.

## Reproduce

Requirements: R ≥ 4.5 (the analysis uses base R only), Python 3 (standard
library only, for the independent verifier), and one SHA-256 tool for the
input check: the R package `openssl` if it is installed, otherwise the system
command `sha256sum` (GNU coreutils) or `shasum` (macOS, most Linux
distributions). From this project's folder (`projects/42-agri-index-insurance/` of the
theme repository):

    Rscript --vanilla run_all.R

`--vanilla` keeps the run offline and package-free: it skips `.Rprofile`, and
`run_all.R` itself never activates renv or uses the network. Without
`--vanilla`, `.Rprofile` activates the project's renv library, and renv
downloads itself on first use if it is not installed.

This checks the four input files in `data/derived/` against their SHA-256 in
`data/MANIFEST.csv`, runs the analysis, writes every table in
`results/tables/` and the figure in `results/figures/`, and runs an
independent Python re-computation of the contracts, payouts, losses and
the summary metrics (`src/verify_independent.py`). It takes a few seconds.
If `python3` is not found, `run_all.R` skips the verifier, prints
"independent verifier NOT run" and still exits successfully; in that case run
`python3 -I src/verify_independent.py --root .` separately before relying on
the results.

Tests use synthetic data only and need `testthat`, pinned in `renv.lock`.
Restoring it needs network access the first time (renv and the packages are
downloaded from CRAN); after that the tests run offline:

    Rscript -e 'renv::restore()'
    LANG=en_US.UTF-8 Rscript -e 'testthat::test_dir("tests/testthat")'

Rebuild the Research Brief and the slides from `results/` (needs `latexmk` and a TeX
distribution with Beamer):

    bash paper/build.sh

Pre-publication safety checks (paths, e-mail addresses, metadata, residue
files): `bash tests/check_public_safety.sh`. Maintainers can add their own
patterns, kept outside the repository, with `PAII_PRIVATE_PATTERNS=FILE`.

### Parity with the original run

The original implementation used Spanish labels. A comparison recorded on
2026-11-28 (`results/PARITY_REPORT.md`, made with `src/check_parity.R`) found
all 13 tables of a stored reference run of that implementation reproduced with a
maximum absolute difference of 0 (tolerance fixed in advance: 1e-10). This is
a recorded result, not something a clone can re-check: the reference run and
the four intermediate long-format source files named in `data/MANIFEST.csv`
are not distributed. Since v1.1.0, `mag_source_selection.csv` names the MAG
workbooks by public file name and sheet instead of local folder paths;
`check_parity.R` strips those folders from the reference before comparing,
and the recorded comparison has not been rerun since that change.

### Rebuilding the inputs from the publishers

`data/derived/` holds small line-level selections of the inputs (under 1 MB in
total). `data/download/` has scripts that rebuild them from the original
publishers: the MAG workbook and the CHIRPS rasters need no credentials;
MODIS NDVI must be requested through NASA AppEEARS with a free Earthdata
account. This audit path needs optional packages and network access, is not
run by `run_all.R`, and has not been run end to end for this release: see
`data/README.md` and `data/download/README.md`. Treat it as a provenance
check and a best-effort rebuild, not an exact reconstruction: the CHIRPS
script records raster hashes after download rather than checking them against
a pinned inventory, CHIRPS may be reprocessed by its producer, and the MODIS
request runs to the latest available month, so its bundle is not pinned.

## Project layout

Paths are relative to this project's folder.

| Path | Content |
|---|---|
| `run_all.R` | Entry point: inputs → analysis → results → verifier |
| `src/` | Analysis functions (`R/`), input preparation, parity check, Python verifier |
| `data/` | Derived inputs, `MANIFEST.csv` with SHA-256, downloaders |
| `results/` | Tables, figure, parity report |
| `paper/`, `slides/` | Research Brief and slides (LaTeX sources and PDFs) |
| `docs/` | Methodology and column dictionary |
| `validation/` | Dated specification, deviations, code and results of the check of the departmental yields |
| `tests/` | `testthat` tests on synthetic data (`testthat/`) and pre-publication safety checks (`check_public_safety.sh`) |

## Data and licenses

Code: MIT ([`LICENSE`](../../LICENSE), at the root of the theme repository). Data keep the terms of their publishers; each source,
its terms of use and its citation are in [`DATA_SOURCES.md`](DATA_SOURCES.md):
CHIRPS v3.0 (UCSB Climate Hazards Center), MODIS MOD13A3 v061 (NASA LP DAAC),
departmental soybean statistics of the Ministry of Agriculture and Livestock
of Paraguay (MAG–DCEA, open data portal datos.gov.py) and the USDA FAS GAIN
crop calendar. The MAG data are public information that article 38 and Annex II of
Decree 4064/2015, which regulates Law 5282/2014, license for transformation
and redistribution with attribution
(<https://informacionpublica.paraguay.gov.py/public/decreto_4064.pdf>,
<https://www.bacn.gov.py/leyes-paraguayas/3013/ley-n-5282-libre-acceso->);
no dataset-specific record of the workbooks was found on datos.gov.py,
which was under maintenance. The publisher's last update is unknown. The INE 2022 department boundaries
are used only to rebuild the rainfall and NDVI aggregates and are not
redistributed; their dataset-level terms are not verified either (the INE
states its general terms at <https://www.ine.gov.py/microdatos/license.php>;
the licence page of that dataset on datos.gov.py could not be read on
2026-11-29). This repository is
not official and is not sponsored by the MAG, the INE or the Paraguayan State.

## Citation

See [`CITATION.cff`](../../CITATION.cff) at the root of the theme repository,
which covers this project. Version 1.0.0 remains in its original
repository, [paraguay-agri-index-insurance](https://github.com/Juan-Gonzalez-M/paraguay-agri-index-insurance).
