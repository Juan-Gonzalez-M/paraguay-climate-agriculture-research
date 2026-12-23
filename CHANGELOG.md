# Changelog

## v1.1.0 (2026-12-23)

- Project 43 added (Research Brief, preliminary, descriptive): drought and low
  river against soybean harvests, 1981–2026. Derived outputs only; daily and
  monthly river levels are not redistributed, because their terms could not be
  verified, so the published timeline figure is kept and not redrawn from a
  clone.
- Projects 10 and 42: shorter Research Briefs and slides replace the previous
  ones under the same names (`note`, `slides`). No estimate changed.
- Project 10: the Brief, the slides and the README now also say that the pooled
  December–February interval includes zero without the 2023/24 season. The
  estimate was already in `results/sensibilidad/eliminacion_campania.csv`.
- Project 42: the 2024/25 publisher mark "(1)" is no longer called
  unexplained. Another edition of the series, already in project 10's data,
  says that those figures are based on the 2025 National Agricultural Survey
  (Eastern Region) and a projection (Western Region). The texts now say that
  59% of the combined contract's lead over rainfall comes from two seasons
  with an almost common factor and the rest from that single season.
- Project 42: `validation/` added: the dated specification, deviations, code
  and results of a check of the departmental series, still in progress. Its
  specification has no external timestamp.
- Wording only: some sentences of the three Briefs, the slides of projects 10
  and 42 and the README files are more precise or claim less. No number
  changed.
- `README.md` presents the three projects side by side, each with its
  question, its readers and its result.
- Layout only, no result changed: `projects/*/code/` renamed to `src/`,
  `checks/` to `tests/`, README files with standard section headings, and a
  root `run_all.sh` that delegates to a project. Earlier entries below keep
  the old paths.

## v1.0.3 (2026-12-04)

- Project 10: the abstract and the opening section no longer describe the
  seasons in which departmental yields change in nearly the same
  proportion; the abstract keeps the caveat that the pooled slope is
  sensitive to which seasons enter the sample. That property of the
  published series is described once, in neutral terms, in the data
  section, and in the same tone in the results, limits, conclusion,
  READMEs, DATA_SOURCES and slides. The closing paragraph on code and
  validation is removed. Eight published references on weather and crop
  yields, drought measurement, satellite yield monitoring, index insurance
  and panel standard errors are added and cited in the text.
- Project 42: the abstract and the first slide state the question as the
  choice of index for a parametric contract; the description of the
  departmental breakdown of the published series uses the same neutral
  tone as project 10.
- No number, table, figure or result changed.

## v1.0.2 (2026-12-04)

- Notes only, projects 10 and 42: references move from the end to just
  before the appendix, start on a new page, and the appendix starts on the
  page after them; in project 10 the first appendix table is placed below
  the appendix heading. No text, number, table, figure or claim changed.

## v1.0.1 (2026-12-04)

Presentation only, in projects 10 and 42. The Research Brief abstracts open
with the question; run-in paragraph headings and bold list labels become
connected prose; the slide decks keep a short body (claim titles, a figure,
a table or two to four bullets) and move definitions, formulas, data and
method details to a labelled appendix (A1, A2, ...) with link buttons, and
add a closing slide. No figure, table, number, result or caveat changes;
`numbers.tex`, `paper/tables/`, figures and `results/` are unchanged.

### Also in v1.0.1: content and documentation changes after v1.0.0

No existing number, table or figure changes. Project 42 adds one post-hoc
table and three macros to its `paper/numbers.tex` (last entry below); every
other macro and every existing file in `results/` is unchanged.

- `README.md`: the climate and inflation line is listed as a Working Paper
  in its own repository,
  [paraguay-climate-inflation](https://github.com/Juan-Gonzalez-M/paraguay-climate-inflation),
  and the notice at the top says so. The Conventions list states in one
  sentence how the code was reviewed; the project 10 README, Research Brief
  and slides no longer repeat it.
- Project 10 Research Brief: the Method section names the declared main
  specification (the pooled equation, without season effects; season fixed
  effects are a pre-specified check), and the first results paragraph shows
  the pooled slope and the slope with season fixed effects together.
- Project 42 Research Brief: Section 3 (what was fixed in advance) is
  shortened; its chronology moves to a new Appendix B without change of
  meaning. Project 42 title and Section 3 wording as in its own changelog.
- Rebuilt: both Research Briefs and the project 10 slides; the project 42
  slides are rebuilt for the wording change in its own changelog.
- MAG licence (both projects): the MAG data are declared as public
  information that article 38 and Annex II of Decree 4064/2015 (regulating
  Law 5282/2014) license for transformation and redistribution with
  attribution, replacing "dataset-level redistribution terms not verified"
  in `DATA_SOURCES.md`, the READMEs and the project 42 manifest; no
  dataset-specific record of the workbooks was found on datos.gov.py. The
  INE terms remain not verified.
- External review of both projects (minimal corrections). Project 10
  Research Brief, slides and README: the headline intervals are called
  exploratory; December–February is said to have been kept by the written
  window-comparison rule, a retrospective comparison; the interval with
  season effects is said to admit associations of relevant size; the
  expanding-window cuts are said to be retrospective (SPEI, soil-moisture and
  NDVI baselines include later information); the production error is called
  conditional on the observed area; the November–January flowering window is
  stated as an assumption; programming languages are no longer named in the
  PDFs. Project 42: see its `CHANGELOG.md` (fixed-season loss-benchmark
  sensitivity, chronology attributed to the saved versions and outputs the
  author keeps, conclusions limited to these contracts, this sample and this
  loss measure). `DATA_SOURCES.md` (root and project 42) and `README.md`:
  reproduction from the published derived files is distinguished from an
  audit from the original sources, whose missing pieces are listed; the MAG
  and INE terms are marked "not verified at dataset level". Rebuilt: both
  Research Briefs and both slide decks (same page counts).

## v1.0.0 (2026-11-30)

First public release. Preliminary research in progress.

### Project 10: MAG sensitivities completed (2026-11-29)

- `code/sensibilidad_asignacion_mag.R` also writes
  `results/sensibilidad/asignacion_mag_origen.csv` (screen that drops the
  origin season of each marked transition) and
  `results/sensibilidad/mag_diferencias_exclusion.csv` (adjacent-season
  differences without the marked pairs, and also without the two nearly
  allocated transitions); the earlier CSV files are byte-identical.
  `check_parity.py` compares them as a third MAG group. The Research Brief, slides and
  README describe the season-effects result as a conditional reading, no
  longer attribute the identification of the pooled model to the national
  change alone, and report the differences as fragile to which pairs are kept.

### Project 42 integrated (2026-11-29)

- Project 42 (index insurance for Paraguayan soybean), first released as its
  own repository `paraguay-agri-index-insurance` (v1.0.0, which remains
  there), moves into `projects/42-agri-index-insurance/` at its v1.1.0 as a
  preliminary project of this theme. It was copied without its git history,
  licence file (identical MIT text) or citation file; its code, inputs,
  results, Research Brief, slides, tests and checks are kept, and only usage notes,
  links and the location statements changed (see its `CHANGELOG.md`). Its
  input checksums are unchanged, and `run_all.R` reproduces its `results/`
  byte for byte from the new location.
- `README.md`: the theme now has two projects with code; project 42 is
  presented with its methodological reading. `DATA_SOURCES.md`: the MAG data
  are shared by both projects, each keeping its own self-contained copy (not
  deduplicated). `CITATION.cff` lists both projects.
- New `checks/check_public_safety.sh` for the whole repository: the rules of
  the project 42 check (local paths, e-mail addresses, secrecy or draft
  markers, private patterns, residue files, PNG/PDF metadata, files over
  5 MB) applied to every file git would publish, followed by the unchanged
  project 42 check on its folder.
- Project 10 README: the related-work link points to project 42 in this
  repository.

### Project 10 and repository

- Project 10 (drought, heat and departmental soybean yields): the v3
  (leave-one-season-out) and v4 (expanding-window) analysis scripts,
  byte-identical to the research record (their SHA-256 match the original
  runs of 2026-09-29 and 2026-10-04).
- Inputs distributed as row filters of the author's department-level files
  (`data/derived/`), with SHA-256 checksums and the filter of each file in
  `data/MANIFEST.csv`, checked by `code/check_manifest.py`. The ERA5-Land file
  later gained two variables that this analysis does not use; without them it
  has exactly the SHA-256 recorded by the original runs, which
  `code/build_derived.py` checks before writing.
  `check_manifest.py` requires exactly the four expected files and checks the
  number of CSV records and the local filter (`nivel_geo`, `variable`) of
  every record. The source hashes refer to files that are not distributed
  and are not checked.
- Parity with the original runs (`code/check_parity.py`, tolerances fixed
  before running): the 18 CSV outputs are byte-identical
  (`results/PARITY.json`). The checker requires two distinct existing
  directories, the explicit list of 18 CSV files on both sides and a header
  plus at least one data row in each, so it cannot pass on empty input.
  Figures and run logs are regenerated and not compared.
- Computational re-implementation of the v4 comparison in Python
  (`code/verify_independent.py`), written from the Spanish specifications
  without reading the R code. It rebuilds the panel, re-estimates OLS and
  checks the aggregate v4 metrics (RMSE, production errors, wins, sign test):
  131 checks pass with a maximum absolute difference of about 1e-11
  (tolerance 1e-8). It does not cover individual predictions, the
  Driscoll–Kraay inference or the implied adjustment. The v3 and v4 specifications
  label the NDVI reference period differently ("2001–2020" and "2000–2019");
  both mean the 2000/01–2019/20 seasons (harvest years 2001–2020), which is
  what the code uses and what the Python re-implementation reproduces.
- Spanish research record (specifications and results of v1–v4) in
  `docs/es/`; `docs/es/README.md` marks it as historical and adds editorial
  notes. The historical text is kept, with four kinds of marked edits: run
  identifiers without the author's private output folder, a bracketed
  editorial note explaining the project numbers 09, 12 and 13, a working note
  on sowing dates in the v3 specification attributed to the author, and "Corrección
  (2026-11):" notes next to the passages that overstate the results.
- `archivo_origen` in `data/derived/` (MAG, ERA5-Land, MODIS) gives public
  identifiers instead of the author's local acquisition paths: workbook
  file name, sheet and cell for MAG, dataset identifiers for ERA5-Land and
  MODIS (`code/build_derived.py`, `PUBLIC_ORIGIN`). No other field changes;
  `data/MANIFEST.csv` holds the new SHA-256, and the 18 CSV outputs stay
  byte-identical.
- MAG common-factor transitions (`code/diagnostico_asignacion_mag.R` and
  `code/sensibilidad_asignacion_mag.R`, step 3b of `run_all.sh`, outputs
  `results/sensibilidad/mag_asignacion.csv` and
  `results/sensibilidad/asignacion_mag_reestimacion.csv`; written for this
  release): department yield and area ratios between consecutive seasons,
  with a common-factor mark (relative range below 0.01, strictly below 1e-6),
  and the headline model re-estimated without the department–seasons whose
  yield comes from a marked transition. Reported at the top of both READMEs
  and in `DATA_SOURCES.md`. `check_parity.py` compares the two files as a
  second supplementary group. The v3 and v4 outputs are unchanged.
- After a second review of the MAG common-factor analysis (2026-11-29):
  `mag_asignacion.csv` gains columns at the end (earlier columns and rows
  unchanged): the IDs and the relative range of the departments within 1% of
  the median, a descriptive nearly-allocated mark, and yield-only, area-only,
  joint and union marks per transition. `sensibilidad_asignacion_mag.R`
  validates the diagnostic (required columns, logical flags, transition keys,
  department lists), re-runs it on the same MAG input and stops unless it is
  reproduced, and writes two new files:
  `results/sensibilidad/asignacion_mag_variantes.csv` (partial allocation,
  area, joint and union sample sensitivities) and
  `results/sensibilidad/mag_diferencias.csv` (adjacent-season differences in
  log yield with department and transition fixed effects, a different
  estimand). `asignacion_mag_reestimacion.csv` is unchanged. The MAG group of
  `check_parity.py` holds the four files, and the new `--release` option
  requires every supplementary group on both sides when a fresh run is
  compared with `results/`. The READMEs and `DATA_SOURCES.md` now lead with the
  full-panel within-campaign estimate and present the deletion results as
  sample sensitivities; all their MAG figures are generated from the CSV files.
- Release sensitivities (`code/sensibilidad_campania.R`, step 3 of
  `run_all.sh`, outputs in `results/sensibilidad/`; written for this release,
  not part of the research record): pooled fit vs season fixed effects
  (December–February and November–January), deletion of each season and of
  the three drought episodes jointly, R1, R2 and R4 of the v1 record rebuilt
  from the published panel (R3, March SPEI-6, needs an undistributed series),
  intervals with the t critical value with G − 1 = 17 degrees of freedom as a
  small-G sensitivity, and the two objectives of the v4 comparison (log-yield
  RMSE and production error). It re-runs v3 in a temporary folder and stops
  unless it reproduces the published panel and coefficients. The v3 and v4
  outputs are unchanged. `check_parity.py` compares the five new CSV files
  when both directories hold them; `results/PARITY.json` was re-checked on
  2026-11-29 against the current `data/derived/`.
- "Retirada (2026-11):" notes next to each overstated passage of the
  Spanish record, which is otherwise kept.

### Corrections to the reading of the research record

- **No pre-season forecast.** The v4 record reads the expanding-window result
  as a severe-drought alert "with prior information". The test uses each
  target season's own in-season climate, and the indices are standardised on
  reference periods that include later years. This release describes v4 as a
  retrospective evaluation conditional on observed climate and withdraws the
  alert reading.
- **The v4 gain is one season.** Leaving 2021/22 out of the evaluation
  (without re-estimating), the pooled RMSE over 135 department–seasons is
  27.1 for the baseline and 28.2 for v1.
- **Sign of the implied loss.** The v1 specification writes the factor as
  `1 − exp(−β̂·x/100)`; the code computes `exp(−effect/100) − 1`, so that
  positive values are tonnes attributed to observed climate. The executed
  formula is kept and documented. The result is described as an in-sample
  counterfactual adjustment, not a loss estimate.
- **Associations, not effects.** Without season effects the drought
  coefficient also absorbs coincident nationwide shocks; with them it falls
  from 17.9 to 5.7 [−2.0; 13.4] (record v1, R2). The release says so.
- **A pooled association that attenuates with season fixed effects.** The
  release reads the drought coefficient this way: 5.7 [−2.0; 13.4] with season
  fixed effects, and 7.44 without the three drought episodes of the record.
- **Measurement break in the MAG series in 2021/22** ("Datos del Censo",
  departments entering the panel, area jumps of PY-16 and PY-17 in 2019/20,
  no area weighting), documented as a limitation.
- **Climate exposures not rebuildable from source**, documented in
  `DATA_SOURCES.md` and the project README.
- **Two objectives.** Log-yield RMSE and production error rank the models
  differently; 2021/22 contributes 124% of v1's net reduction in squared
  errors; one of v1's seven wins (2017/18) is marginal.
- **Coverage and rounding.** Production errors refer to the evaluated
  departments (13 in 2021/22, of 16 in that season's panel); the v1 error in
  2021/22 is 22.5%, not 22%.
- Three further projects of the theme are described without code.
