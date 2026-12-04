# Methodology

This document has two parts. Part A is an English translation of the
analysis contract, dated 2026-10-11. Part B describes the methodology as
executed by `run_all.R`. Where the code makes a choice that the contract
leaves open, Part B says so.

**What was fixed before the results, and what was not.** The sequence below
rests only on the saved versions of the contract and the stored run outputs
that the author keeps. Neither the private versions nor the outputs of each
run are in this repository, and none carries an external timestamp, so the
sequence cannot be verified from the repository. These records date saved
versions and outputs; they do not date decisions or establish which results
had been seen. A version of the contract was saved in the author's version
history on 2026-10-11, earlier than the first stored run that produced
evaluation results, made the same day. That version
contains everything in Part A except two paragraphs: the support rule and
the selection of a single MAG workbook. In their place it said that
overlapping MAG workbooks were accepted only when their values were
identical, and that a discrepancy stopped the run. The two paragraphs appear
in the version last saved later the same day, after the first stored run
with evaluation results. The stored outputs show a first attempt that
stopped before computing any evaluation metric (one department had too few
training campaigns for a trend), and the first complete run already applied
the support rule. The stored summary metrics, department support and
evaluation panel of every complete run are identical, so the runs agree;
the records do not date when either paragraph was decided. The phrase "fixed
before computing results" in Part A is the contract's own wording and should
be read with this paragraph. The pooled reading of the trigger quantile is
not in the contract (see Part B); the first stored complete run already
implements it. The post-hoc diagnostics were added after the results. In
this project "pre-specified" refers to the elements of that saved version.
Separately from this sequence, the training budget is fixed at 10 for every
contract, and every threshold, normalization, payout scale and trend is
calibrated on the training seasons only.

## Part A. Pre-specified analysis contract (translation)

This contract fixes a small comparison of tail protection; it does not choose
an index after inspecting the results.

### Population, time and variables

The population is the panel of Paraguayan departments with positive
**soybean** area and yield in the departmental MAG file, campaigns
2007/08–2024/25. Each campaign `c/c+1` is indexed by its starting year `c`.
Rainfall is the CHIRPS sum from December `c` to February `c+1`, and vegetation
is the mean MODIS NDVI from November `c` to January `c+1`. All three months are
required. The calendar corresponds to the documented harvest window of the
main ("zafra") soybean crop; it does not identify the exposure of individual
farms. *(Translator's note: the December–February rainfall window only
overlaps the published harvest period, late December to mid-March; it is not
contained in it and was not chosen on phenological grounds. See Part B.)*

Training is 2007/08–2015/16 and the frozen evaluation is 2016/17–2024/25. No
evaluation campaign is used to set triggers, normalizations, budget, trend or
contracts. All indices are standardized by department using the training
sample only.

**Support rule fixed before computing results:** only departments with
complete and valid observations of yield, area, rainfall and NDVI in all nine
training campaigns are kept. This lets the normalization and the trend be
estimated with the same past for every department; departments that enter
late or have a shorter history are recorded as excluded, and they are neither
filled in nor used as evidence of absence of loss.

MAG may contain overlapping workbooks. The source is fixed as the workbook
`1 - SERIEHISTORICA_16_principales.xlsx` (datos.gov.py), sheet `SOJA`; each
value is identified by workbook, sheet and cell
(`1 - SERIEHISTORICA_16_principales.xlsx#SOJA!R49C2`). The disposition of
duplicates or versions is not inferred from equal values. The workbook
`SERIE_HISTORICA_CULTIVOSTEMPORALES.xlsx` is outside the selected source.
Departmental sums are not mixed with national totals.

### Hypothetical loss and payout unit

For each department a straight line of published yield (kg/ha) on the
starting year is fitted, on the training sample only. Its prediction in the
evaluation sample is the explicit counterfactual yield `y*`. The hypothetical
percentage loss is `L = max(0, 100 × (1 − y/y*))`. It is not an observed loss
nor a causal effect of climate; it does not include price, insured area,
costs, debt or damage within the department.

The payout is expressed as a percentage of an imaginary unit sum insured.
There is no currency, premium, commercial deductible, reinsurance or
settlement rule.

### Contracts compared

Three binary rules are used, fixed before computing evaluation losses:

| Code | Signal and trigger | Gross payout |
|---|---|---:|
| `rain_dec_feb` | departmental standardized rainfall less than or equal to its training 1/3 quantile | 30 |
| `ndvi_nov_jan` | departmental standardized NDVI less than or equal to its training 1/3 quantile | 30 |
| `combined_15_15` | each of the two triggers above | 15 per trigger |

In each contract the gross payout is multiplied by a constant set in training
so that the mean payout is exactly 10 units per department-campaign. This
normalization makes budgets comparable without estimating premiums. The same
triggers and constants are applied unchanged to the evaluation sample.

### Estimands and decision

The primary comparison is the mean uncovered loss `max(L − payout, 0)` in bad
campaigns. A bad campaign is defined, before results, as one whose mean of
`L` weighted by published area reaches 10%. Also reported are all campaigns,
payouts when `L = 0`, the reduction of `E[L²]`, and the share of uncovered
loss when `L ≥ 20%`. The RMSE between payout and `L` is shown as a secondary
diagnostic: it is not the design objective.

The single sensitivity, specified here, excludes 2021/22 from the evaluation
without recalibrating anything. No additional grid is opened if no contract
dominates. The result may be that none protects reliably.

### Reading rules and exclusions

A contract is described as the best in this simulation only if it has the
lowest mean uncovered loss in bad campaigns; no quality for farmers, capacity
to reduce poverty, actuarial viability or lower loan delinquency is
attributed to it. The many departments are not independent campaigns. The
MODIS classification, the climate aggregates and the yields are observed
retrospectively; this exercise is not a test of real-time availability nor a
product recommendation.

## Part B. Methodology as executed

**Unit and sample.** The unit is a soybean department-campaign. The
evaluation window holds nine campaigns (2016/17–2024/25); its 99
department-campaigns are not 99 independent observations, and the time
dimension relevant for statements about events is short.

**Inputs.** `run_all.R` reads the four files in `data/derived/` after checking
their SHA-256 against `data/MANIFEST.csv`: departmental MAG soybean yield and
area, monthly CHIRPS precipitation, monthly MODIS NDVI and the soybean
calendar (see `data/README.md`). The MAG rows are those of the selected
workbook and sheet; the excluded workbook is recorded in
`mag_source_selection.csv`. No duplicate is collapsed (the key
department × campaign × variable must be unique, otherwise the run stops) and
the national total is not used. The number of rows of the full MAG source file
(21,924) is not recomputed from `data/derived/`: it is carried as the
`source_rows` entry of `data/MANIFEST.csv` and reported in
`row_accounting.csv`.

**Calendar check.** The run stops unless the published soybean zafra harvest
window (late December to mid-March) spans the months December to February.
The check compares whole months only: it reads the harvest start month (12)
and ignores the part of the month (`parte_inicio = fines`, late December).
The rainfall index sums all of December, while the harvest begins only in
late December, so the first weeks of December precede the start of harvest:
the window overlaps the harvest months but is not contained in the harvest
window. Since v1.1.0 the status in `calendar_validation.csv` says so,
`month_overlap_with_harvest_dec_mar_not_contained` (it was
`contained_in_published_harvest_dec_mar` in v1.0.0; `code/check_parity.R`
maps it to the label of the original run). The December–February window was
not chosen on phenological grounds (for instance, the flowering and
grain-filling stages most sensitive to water stress); the calendar only
documents the overlap. November–January is recorded as an early signal, not
as a certified crop stage.

**Climate windows.** Rainfall of campaign `c` is the sum of December `c`,
January `c+1` and February `c+1`; NDVI is the mean of November `c`, December
`c` and January `c+1`. A window with fewer than three finite monthly values is
missing. A window input with a duplicated month stops the run, and so does a
missing or non-finite window (or yield or area) in any panel row that enters
the support rule; neither occurs in the distributed inputs. The panel keeps campaigns 2007–2024 with finite, positive yield and
area and both climate windows available (198 department-campaigns).

**Support.** Eleven departments have nine valid training campaigns and are
kept; PY-03, PY-12, PY-15, PY-16 and PY-17 are explicitly excluded for an
incomplete training history (`department_support.csv`).

**Standardization and triggers.** Each signal is standardized by department
with its training mean and standard deviation (`index_normalization.csv`).
The trigger threshold of each signal is the type-7 quantile of order 1/3 of
the standardized training values pooled across departments (one threshold per
signal, `contract_parameters.csv`). Because the values are already
department-standardized, this is the reading of "its training 1/3 quantile"
that the code implements; a department-specific quantile was not computed.
Part A does not settle this choice, and no record outside the author's own
files dates when the pooled reading was adopted, so it should be read as an
implementation choice rather than as part of the pre-specified contract.
A value equal to the threshold triggers.

**Payouts and budget.** Gross payouts are 30 (rainfall), 30 (NDVI) and 15 per
trigger (combined). Each contract's scale is `10 / mean gross training
payout`, so the training mean payout is exactly 10
(`contract_calibration.csv`). In evaluation, realized payouts may differ from
10 because the signals change distribution; the budget is not recalibrated.

**Loss.** The loss is a counterfactual construction, not published data. For
each department, yield is projected with an ordinary least-squares linear
trend on the starting year estimated on the nine training campaigns
(`yield_trends.csv`), and the loss is the positive part of the percentage gap
between published and projected yield.

**Classification and metrics.** A bad campaign has an area-weighted mean loss
of at least 10% (four campaigns; `season_classification.csv`). The tail
gathers department-campaigns whose individual loss reaches 20%. For each
universe (all evaluation campaigns; bad campaigns) and contract (including no
cover) `metrics_summary.csv` reports the mean loss, mean payout, mean
uncovered loss (primary), the reduction of `E[L²]` from `E[U²]` with
`U = max(L − payout, 0)`, the RMSE of payout minus loss, payouts when `L = 0`,
and tail totals and uncovered share. Means are unweighted over
department-campaigns; `metrics_by_season.csv` gives area-weighted means by
campaign. The RMSE was not optimized.

**Sensitivity.** The single pre-specified sensitivity removes 2021/22 from the
evaluation without changing trends, triggers, scales or the bad-campaign
classification (`sensitivity_excl_2021_22.csv`).

**Figure.** `results/figures/tail_protection_bad_seasons.png` (and `.pdf`)
plots the mean uncovered loss in bad campaigns for no cover (equal to the mean
loss) and for each of the three contracts.

**Determinism and checks.** The analysis uses base R only, has no random
component and runs in one thread. `code/verify_independent.py` (Python
standard library only) re-derives from `data/derived/` the input hashes,
support, standardization, quantiles, trends, scales, bad campaigns and every
payout and loss of `evaluation_panel.csv`. `code/check_parity.R` compares the
tables with a reference run of the original implementation; its result is in
`results/PARITY_REPORT.md`.

**Differences from the original implementation.** Output names and labels are
in English; campaign labels use the form `2018/19`. Three input guards were
added or made stricter: the run stops unless both the training and the
evaluation samples are non-empty, if a climate window input has a duplicated
month, and if a panel row entering the support rule has a missing or
non-finite value. None of them changes any result. Numerical parity with the
original run is documented in `results/PARITY_REPORT.md`.
