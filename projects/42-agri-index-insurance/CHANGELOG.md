# Changelog

## Theme repository v1.1.0 (2026-12-23)

- The short Research Brief and slides replace the long ones (`paper/note`,
  `slides/slides`).
- Publisher mark "(1)" of 2024/25: another edition of the series explains it
  (figures based on the 2025 National Agricultural Survey for the Eastern
  Region). The texts now say that 59% of Combined's lead over Rain comes from
  two seasons with an almost common factor and 41% from that single season.
  Entries below keep the earlier wording. No table in `results/` changes.

## Changes after v1.0.0 of the theme repository (2026-12-04)

Minimal corrections after an external review. No existing number, table or
figure changes: every existing file in `results/` is byte-identical, and
`paper/numbers.tex` only gains three macros.

- New post-hoc table `results/tables/sensitivity_loss_benchmark_fixed_seasons.csv`
  (`loss_benchmark_sensitivity_fixed_seasons()` in `code/R/diagnostics.R`):
  the primary estimand under each alternative loss benchmark with the four
  bad seasons of the pre-specified classification held fixed. With the
  training mean NDVI leaves 2.47, Combined 2.55 and Rain 3.84; NDVI also
  leads under the five-season mean and the median, Combined under the
  drought-free trend, and Rain is last under every alternative.
  `paper/make_numbers.R` checks these orderings and writes
  `\UncovFixMean{Rain,NDVI,Comb}`. The Research Brief, slides and README
  report it in one or two sentences and say that the training-mean tie
  reflects the reclassification to a single bad season.
- The lack of discrimination is limited to these contracts, this sample and
  this loss measure; the directional statement about farm-level basis risk
  is withdrawn.
- Chronology (Research Brief Section 3 and Appendix B, abstract,
  `docs/methodology.md`, README): the sequence is attributed to the saved
  versions and stored outputs the author keeps, which date versions and
  outputs, not decisions or which results had been seen; calibration on
  training data is described separately.
- Budget and calibration (abstract, slides, README, `docs/methodology.md`):
  the training budget is the fixed target of 10 for every contract; what is
  calibrated on training data are the payout scales that meet it. The
  equality of runs is limited to the stored outputs that were compared, and
  the sensitivity slide attributes its timing to the earliest saved version.
- MAG provenance and licence: the intermediate MAG file is the same file as
  project 10's (same hash) and was built from several workbooks; the 612
  published rows come from the selected workbook. The MAG data are declared
  under article 38 and Annex II of Decree 4064/2015 (Law 5282/2014) in
  `DATA_SOURCES.md`, the READMEs, `data/MANIFEST.csv` and
  `code/prepare_inputs.R`.
- The sign test p-value is called illustrative (three seasons, plausible
  dependence between campaigns); the results are called retrospective, with
  the availability of the archive versions at settlement not verified and
  NDVI covering all land cover; the November–January NDVI window is stated
  as an assumption.
- `DATA_SOURCES.md`: reproduction from the derived files is distinguished
  from an audit from source (missing: CHIRPS raster inventory, MODIS
  request, check of the MAG workbook); MAG and INE terms are marked "not
  verified at dataset level".

## v1.1.0 (2026-11-29)

### Move to the theme repository

- From v1.1.0 the project lives in
  `paraguay-climate-agriculture-research`, folder
  `projects/42-agri-index-insurance/`, as a preliminary project of the climate
  and agriculture theme. v1.0.0 remains in the original repository,
  [paraguay-agri-index-insurance](https://github.com/Juan-Gonzalez-M/paraguay-agri-index-insurance)
  (tag `v1.0.0`), whose history is not rewritten.
- The licence and the citation file are now those of the theme repository
  (`../../LICENSE`, identical MIT text; `../../CITATION.cff`, which lists this
  project). Commands run from the project folder; usage notes and messages
  say "project root" instead of "repository root", and the slides link to the
  new location. No code path, input checksum or table in `results/` changes.
- The MAG input (`data/derived/mag_soy_department.csv`) is kept as this
  project's own self-contained copy; project 10 keeps its own MAG filter.

No change to any pre-specified result. Every table in `results/` is
byte-identical to v1.0.0 except `mag_source_selection.csv`,
`session_info.txt` and `calendar_validation.csv` (status label only), plus
three new post-hoc tables (see below). The figure
`results/figures/tail_protection_bad_seasons.{pdf,png}` keeps its values but
was restyled (Okabe-Ito colours, serif text, no title inside the plot), and a new
slide version `tail_protection_bad_seasons_slides.pdf` (sans, no axis
title) was added.

### Title and pre-specification wording

- New title: "Rain, Vegetation, or Both? What a Backtest of Parametric Index
  Contracts Can Distinguish for Paraguayan Soybean" (Research Brief, slides
  and `CITATION.cff`).
- The Research Brief (Section 3), the README and `docs/methodology.md` now
  state which design elements were in the contract version saved before the
  first evaluation results, which two rules (department support, single MAG
  release) appear only in a version saved later the same day, and that the pooled
  trigger reading and the diagnostics are not part of it. No number, table
  or figure changes.
- Section 3 of the Research Brief is shortened: the body keeps what the
  saved version fixed, that the record is local, the two rules not in it,
  the pooled trigger reading and the later diagnostics; the chronology moves
  to a new Appendix B, with the same content.

### Wording of the MAG signals (review)

- 2011/12 is described as a nearly proportional cut at the centre of the
  training seasons that shifts the level of the linear trends; the steepening
  is attributed to 2008/09. Both statements refer to excluding each season
  separately from the full training sample (second review); the stored
  benchmark excludes both jointly.
- Publisher marks (census, "(1)"), common-factor transitions detected by this
  study and empty cells (2019/20, PY-03, outside the sample) are distinguished.
- "No departmental variation of their own" becomes "chains of almost common
  factors"; `DATA_SOURCES.md` gives the 2023/24 multiplier on 2021/22 (about
  2.062, new macro `\ChainYieldRatioB` written by `paper/make_numbers.R`).
- The inherited 2022/23 yield pattern is distinguished from the partial
  persistence of the loss map (correlation 0.63), and the channel from the
  MAG construction to normalizations and triggers is stated as the support
  rule only. No result in `results/` changed.

### Reframed headline and MAG licence (third review round)

- **Headline.** The result is now stated as methodological, not as a
  positive finding for the combined contract: the abstract, the opening and
  key-message slides, the conclusion and the README open with the caveat
  that the combined contract's nominal advantage over rainfall depends on
  seasons in which the MAG departmental series has no spatial variation of
  its own (common factor, cumulative rescaled chains) or carries the "(1)"
  mark, so that an evaluation of index contracts with this series cannot
  tell them apart with confidence. The contribution is the diagnosis of the
  series and the reproducible evaluation framework. The ranking is reported
  as the nominal value of the pre-specified estimand.
- **Cumulative chains.** New paragraph and slide text: 2018/19 is reached by
  four consecutive common-factor transitions from the training season
  2014/15 (cumulative yield ratio range 0.061% across the 11 sample
  departments; 1.29% for areas), and 2023/24 is the 2021/22 pattern times
  almost one factor (0.004%); 5 of the 9 evaluation seasons carry no
  departmental variation of their own. The publisher's drought transition
  2010/11→2011/12 (range 1.40%) is named in the Research Brief. Computed by
  `paper/make_numbers.R` from `data/derived/mag_soy_department.csv` and
  existing tables, with checks that stop the build if the statements stop
  holding; no result table changes.
- **MAG licence.** The MAG data are cited under the «Licencia de Uso de la
  Información y los Datos Abiertos Públicos propiedad del Estado
  Paraguayo», the licence of the national open-data portal datos.gov.py;
  content derived from them is governed by that licence, and the repository
  is not official and not sponsored by the MAG or the Paraguayan State.
  This replaces "terms not verified; redistribution permission not
  established" in `DATA_SOURCES.md`, `data/MANIFEST.csv` (licence column
  only; checksums unchanged), `code/prepare_inputs.R`, `data/README.md`,
  the README and the Research Brief.
- README: page and slide counts corrected (Research Brief 11 pages; slides 14 + 3
  backup).

### Reframing and post-hoc diagnostics (after an adversarial review)

- **Census marks and attribution of the margin (second review round).** The
  Research Brief, slides and README now report the publisher's census mark ("Datos del
  Censo 2007/08, 2021/22") on every cell of 2007/08 and 2021/22, state that
  100% of the combined contract's margin over rainfall comes from seasons
  with a common-factor or "(1)" mark (the census season contributes
  nothing), describe the inheritance of the 2021/22 loss geography in
  2022/23 (loss correlation 0.63), report common-factor counts at 1%, 2%
  and 5% tolerances for training and evaluation, and add an illustrative
  exact sign test (p = 0.125). All are computed by `paper/make_numbers.R`
  from existing tables and `data/derived/mag_soy_department.csv`; no result
  table changes.

- **Published MAG series as constructed.** New `code/R/diagnostics.R` and
  `results/tables/mag_allocation_diagnostics.csv`: for each pair of
  consecutive campaigns, the ratio of every department's published yield and
  area to its previous value, flagged as a common factor when the ratios
  differ by less than 1% (7 of 17 yield transitions, 8 area transitions; two
  yield transitions exact to floating-point precision). From 2017/18 to
  2018/19 all 13 departments' yields change by −24.1% to −23.5%; from 2021/22
  to 2022/23 all 16 by +91.5% to +91.7%. `mag_allocation_advantage.csv`
  decomposes the combined contract's margin over rainfall: 59.2% from those
  two seasons, 40.8% from 2024/25 (publisher mark "(1)" on every cell), 0%
  from 2021/22. README, Research Brief and slides now describe the exercise as a
  backtest against the published MAG series as constructed, whose
  departmental variation in those campaigns is not independent, "consistent
  with proportional allocation or projection by the publisher" (no cause is
  asserted).
- **Loss benchmarks.** `sensitivity_loss_benchmark.csv` reports the primary
  estimand with payouts and the 10% threshold fixed under the linear trend
  (reproduces the headline), the training mean and the mean of the last five
  training seasons (only 2021/22 bad; the three contracts tie at 7.23 and
  8.02), the training median and a linear trend without the publisher's
  drought seasons (2018/19 and 2021/22 bad; combined lowest). An external
  reviewer's figure for the last benchmark (only 2021/22 bad) was not
  reproduced: by OLS, checked independently, 2018/19 has a 13.3% weighted
  loss under it.
- **Area weighting** next to the headline: combined 12.32, NDVI 13.55,
  rainfall 13.72 (NDVI moves ahead of rainfall).
- **Jensen.** The combined payout is the average of the two single payouts
  and uncovered loss is convex, so the combined contract never does worse
  than their average (0 violations); the bad-season averaging gain (1.41)
  exceeds the gap between the single contracts (1.28). The empirical content
  is the 0.77-point margin over the better single contract.
- **Excluding 2021/22** is no longer presented as robustness: all contracts
  pay identically in that season, so the pre-specified sensitivity cannot
  change the ranking; it is reported as descriptive.
- **Wording.** Pre-specification claims replaced by what the code does
  (training-only estimation of thresholds, normalizations, payout scales and
  trends; unresolved timing of the pooled-trigger choice); the conclusion is
  restricted to the linear-trend benchmark; "All inputs are public" replaced
  by the status of each input; the generator is described as producing
  reported tables and numerical summaries and encoding fixed design
  constants. README: NDVI pays least without loss only within bad seasons (30
  against 105 and 180); over all evaluation department-seasons it pays most
  (330 against 285 and 240).
- **Limitations.** The December–February window was not chosen on
  phenological grounds; the climate results are a frozen-input backtest
  (CHIRPS raster inventory and retrieval date, MODIS request identifier, date
  and hashes not recorded; reconstruction not proven).
- **Calendar label.** `calendar_validation.csv` status
  `contained_in_published_harvest_dec_mar` becomes
  `month_overlap_with_harvest_dec_mar_not_contained` (R and Python);
  `code/check_parity.R` maps it to the original run's label.
- **Coverage guard.** `build_panel` (R) and the Python verifier stop when a
  department-season of the contract period with valid yield and area has no
  climate window, instead of dropping it in the join. New tests.
- `data/README.md`: the final file-by-file replacement of `data/derived/` is
  not atomic; only failures before it leave the directory untouched.
- `results/tables/session_info.txt` loses its trailing whitespace.
- `paper/make_numbers.R` generates the new numbers and tables and stops if
  the text's claims about them no longer hold.

### Earlier v1.1.0 corrections

- `code/prepare_inputs.R` no longer writes into `data/derived/` before
  validating: it checks that all four source files exist and match their
  SHA-256 in `data/MANIFEST.csv`, builds and verifies every derived file in a
  staging directory, and replaces the distributed files only if every check
  passed. New tests (`tests/testthat/test-prepare_inputs.R`) cover a one-row
  MAG source with CHIRPS missing, mismatched source hashes and a staged file
  that fails verification.
- MAG workbooks are identified by public file name, sheet and cell
  (`1 - SERIEHISTORICA_16_principales.xlsx#SOJA!`) instead of local folder
  aliases, in `results/tables/mag_source_selection.csv`, the code that writes
  it, the Python verifier and `docs/methodology.md`. The selected rows (612)
  do not change. `code/check_parity.R` strips the folders from the reference.
- `results/tables/session_info.txt` keeps only the BLAS/LAPACK library file
  names, not their directories.
- `DATA_SOURCES.md`: USDA report title, file and URL; MODIS request (bundle)
  and coverage; INE boundary URL and expected SHA-256; publisher's last
  update ("unknown") separated from the retrieval date. MAG was first marked
  "terms not verified; redistribution permission not established" (replaced
  by the portal licence later in v1.1.0, see above). The CC0 labels
  for CHIRPS and MODIS in `data/MANIFEST.csv` and `code/prepare_inputs.R` are
  replaced by "CC0 not verified".
- README: size of the headline difference (0.77 percentage points of the sum
  insured, unweighted mean across bad department-seasons), retrospective
  evaluation without formal inference, unresolved timing of the pooling
  choice next to the pre-specification claim, the 13-table parity as a
  recorded comparison, the upstream rebuilds as best-effort provenance
  checks, and that `run_all.R` skips the verifier when `python3` is missing.
- `data/README.md`: "17 departments and Asunción" instead of "18
  departments". Version 1.1.0 in `CITATION.cff` and `paper/note.tex`.

## v1.0.0 (2026-11-28)

First public release.

- Analysis of three pre-specified index contracts (rainfall, NDVI, combined)
  for departmental soybean losses in Paraguay, training 2007/08–2015/16 and
  evaluation 2016/17–2024/25, in base R (`run_all.R`, `code/R/`).
- Offline entry point: `Rscript --vanilla run_all.R` does not activate renv
  or use the network; the input check needs the R package `openssl` or the
  system tool `sha256sum` or `shasum`.
- Input guards that stop the run on a duplicated month in a climate window or
  on a missing or non-finite value entering the support rule (also in the
  Python verifier); they do not change any result.
- Derived input files with SHA-256 checksums (`data/MANIFEST.csv`) and
  scripts that rebuild them from the publishers (`data/download/`);
  `mag.R --install` replaces the MAG input only after its SHA-256 matches.
- Results tables and figure (`results/`), with numerical parity against the
  stored reference run of the original implementation (13 tables, maximum
  absolute difference 0).
- Independent Python verifier (standard library) that rebuilds the
  contracts, payouts and losses and checks every headline metric.
- Tests on synthetic data (`tests/testthat/`); restoring `testthat` with
  `renv::restore()` needs network access the first time.
- Research Brief (`paper/note.pdf`) and slides (`slides/slides.pdf`), with every number
  generated from `results/` by `paper/make_numbers.R`.
