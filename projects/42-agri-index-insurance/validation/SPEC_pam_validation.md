# SPEC v2 — Provenance of MAG departmental soybean yields, and external concordance with IBGE PAM

> Dated record. For the public version, references to working files, tools and people were removed or reworded; no rule, date, order of entries or result was changed. The commit hashes cited belong to the author's own history and cannot be checked in this repository.

Status: **dated specification, v2, with no external timestamp.** v1 was committed as `280eac4`; v2 replaces it after a design review that found v1
inadequate (see the final section). v2 was written on 2026-12-01 at 20:38 -03.
**Timestamp:** the plan asked for an external timestamp before any PAM value was consulted; none was obtained (see `DEVIATIONS.md`). The hash of
the local commit that adds v2 is the only timestamp. Being local, it is weaker than an external one.
**State of data when v2 was written.** PAM table 1612 was downloaded once on 2026-12-01 at 20:33 -03, to
`validation/data/raw/pam_1612_n6_ms_pr_2001_2025.json` (SHA-256 `6788b4f4…0d30786`). Only metadata was inspected: 478 municipalities ×
25 years × variables 109/216/214/112, and the symbol counts (`-` 3495, `...` 68). **No PAM value has been read.**
Geometry: `MS_Municipios_2022.zip` was downloaded (SHA-256 `91738d94…7dbaf987`). The PR mesh returned HTTP 502 and the INE PY geojson returned a
maintenance page. There was one attempt each and no retries.
Anchors (MAG): `results/tables/mag_allocation_diagnostics.csv` SHA-256 prefix `01d3ca854e9e1615`; `data/derived/mag_soy_department.csv`
`420442f8b785f3fb`. Deviations after data are seen go to `validation/DEVIATIONS.md` (dated). The pre-specified result is always reported.

Questions, in priority order:
- **Q1 (primary):** for each season, are MAG departmental area and production a fixed allocation of a national total, or a departmental measurement?
- **Q2 (secondary):** in seasons not explained by allocation, do MAG local deviations agree with Brazilian ones beyond a minimum relevant level?
- **Q3 (secondary, contribution):** out of sample and at equal budget, how much uncovered loss does a contract chosen on reallocated yields add?

## 1. Primary test — reconstruction of the MAG allocation (in-repo data only)

**Data.** `mag_soy_department.csv`: `soja_superficie` (ha) and `soja_rendimiento` (kg/ha), 17 departments, 2007/08–2024/25. Departments
with positive area: 11–13 per season until 2020/21, 16 from 2021/22. Production `Q_jc = y_jc × A_jc / 1000` (t).
**Interpretation of the anchors.** The publisher marks 2007/08 and 2021/22 as census data (CAN 2008, CAN 2022). The MAG summary for 2013/14 says
its department weights come from CAN 2008. The anchor shares are MAG's own published values in the anchor seasons. A cross-check of those
values against the CAN 2008 and CAN 2022 departmental tables is a secondary task (a CAN PDF is needed; not done here).
**National totals.** The primary total is the `TOTAL` row of the same MAG workbook, sheet `SOJA` (`1 - SERIEHISTORICA_16_principales.xlsx`; the
parser `data/download/mag.R` detects that row but does not keep it). The fallback is the sum over departments. Whenever both exist, the two are compared, and
any gap above rounding is reported, because a TOTAL that differs from the sum is itself evidence about construction. Fetching the
TOTAL requires re-reading the public workbook (author's decision). Until then, only the fallback is available.
**Precision and rounding tolerance.** In the derived file, some cells are integers and others carry unrounded decimals (e.g. 2022/23 yields:
17/17 decimal). Unrounded decimals point to values computed by formula. Tolerance is set by cell and variable:
- an integer cell is taken to be rounded to 1 unit. Its relative bound is `0.5 / x_jc`, plus the same bound for the reference value;
- a decimal cell has a bound of `1e-9` (floating point);
- production inherits `τ_Q,j = τ_y,j + τ_A,j`, where `τ_y,j` is the bound on yield.
**Hypotheses tested by season c and variable v ∈ {A, Q}, separately.** Shares are `s_jc = x_jc / Σ_k x_kc`, computed over the departments
present in both c and the reference season. The deviation is `e_j = s_jc / s_j,ref − 1`. Three reference types are tested:
- **H-anchor(k):** the reference is the anchor k ∈ {2007/08, 2021/22}, using the latest anchor that is not later than c. Before 2021/22, only 2007/08 applies.
- **H-chain:** the reference is c−1. This is the existing ratio screen, but run under rounding tolerance instead of the 1% heuristic.
- **H-root:** the reference is the first season of the chain that contains c.
A chain is a maximal run of consecutive seasons in which H-chain holds. The expected chains are
2014/15→2018/19 and 2021/22→2023/24; the code derives them and does not impose them.
**Classification per season and variable** (area weights are the shares `s_j,ref`). Here `θ_j = max(10·τ_j, 0.01)`:
- **ALLOCATION:** `|e_j| ≤ τ_j` for every department under at least one reference type. Report which type.
- **PARTIAL:** departments holding ≥ 50% of the reference share satisfy `|e_j| ≤ τ_j`, and the others deviate by more than `θ_j`. This means weights with
  local updates.
- **OWN MEASUREMENT:** departments holding ≥ 50% of the reference share deviate by more than `θ_j` under every reference type.
- **INDETERMINATE:** any other case, including deviations between `τ_j` and `θ_j`. A possible cause is an intermediate rounding step that is not documented.
A season's **yield** counts as allocated only if both A and Q are ALLOCATION. It counts as measured only if both are OWN MEASUREMENT.
**Decision (Q1).** For each season, the label above is reported together with its reference.
- The sample-level statement **"MAG departmental yields are largely an allocation"** CONFIRMS if ≥ 9 of 18 seasons have
  ALLOCATION yields under any reference.
- **"MAG yields are largely own departmental measurements"** CONFIRMS if ≥ 9 of 18 seasons are OWN MEASUREMENT.
- Every other result is **MIXED**, and the paper then reports the season list.
- The seasons classified OWN MEASUREMENT or PARTIAL make up the set `M`, used in Q2. The evaluation seasons (2016/17–2024/25) are also tabulated
  separately, because they drive project 42.
- This test is deterministic: no sampling inference. Its uncertainty comes only from the tolerance. A sensitivity
  doubles `τ_j`.
**Limits.** ALLOCATION shows that the numbers *can* be reproduced from shares within rounding. It does not identify the producer's procedure. A
departmental measurement whose local shocks happen to be proportional is observationally equivalent. With 11–16 departments, that coincidence is
implausible at decimal precision, but not at 1-ha rounding for small departments, so small departments weigh only through their share.

## 2. PAM series (codes verified on 2026-12-01 via `servicodados.ibge.gov.br/api/v3/agregados/1612/{metadados,periodos,localidades/N9}`)

- **Table and variables.** Table **1612** (PAM). Variables: **109** área plantada (ha), **216** área colhida (ha), **214** quantidade produzida (t), and **112** rendimento médio (kg/ha). Variable 112 is downloaded but
  not used: yields are recomputed.
- **Product and levels.** Classification **c81**, category **2713** "Soja (em grão)". Levels N6, N9 and N3. Periods 1974–2025 with no gaps; every period from 2014 to 2025 was modified on 23/10/2026.
- **Download.** URL used, which returned HTTP 200: `https://apisidra.ibge.gov.br/values/t/1612/n6/in%20n3%2050,41/v/109,216,214,112/p/2001-2025/c81/2713/f/a`.
  For the record: vintage = periods modified 23/10/2026; download 2026-12-01 20:33 -03; SHA-256 as above. The licence/terms of use are **not verified**
  (to be checked by the author). PAM revises past years, so later vintages may differ and are never mixed with this one.
- **Year mapping.** PAM is a civil-year reference: PAM `t` ↔ PY season `(t−1)/t`. This must be **verified before use**:
  - the IBGE PAM technical notes describe the reference period;
  - DERAL (Paraná, `agricultura.pr.gov.br/deral/ProducaoAnual`) separates soja 1ª and 2ª safra and gives the second-crop share for PR;
  - MS has no equivalent split, so its share is reported as unknown.
  If the PR second-crop share exceeds 10% of production in any study year, that year is flagged and the Q2 and Q3 results are also reported without it.
  On the PY side, zafriña was 16.8% of soybean production in CAN 2022 (cuadro 27). MAG mixes both crops, so neither side is a clean first crop.
- **Denominators.** Both are reported. Planted-area yield `1000·214/109` comes first for Q3, because it keeps total losses identifiable. Harvested-area
  yield `1000·214/216` comes first for Q2, unless the MAG denominator is shown to be planted area. That check uses the MAG *Síntesis* definitions; it is **open**, and the author should check it.
- **Symbols.** `-` = absolute zero. `...`, `..` and `X` = missing; each is recorded as its own flag, and none is ever imputed.
  - Planted > 0 with production `-`: yield 0 on planted area, a total loss. It is kept in the data; its harvested-area yield is undefined and flagged.
  - Planted `-`: the unit is not producing that year and is excluded from that year's yields; it does not count as a loss.
  - PAM integers (ha, t) give a rounding bound on yields of `0.5/A + 0.5/Q`. That bound is used only in diagnostics.

## 3. Brazilian units and matching (rules fixed now)

- **Eligibility, using training information only.** A municipality is eligible if:
  - its mean planted area over PAM 2008–2016 is ≥ 1,000 ha;
  - it has valid planted area and production in ≥ 7 of those 9 years.
  A missing value in the evaluation years never removes a unit; it stays missing, and the coverage share is reported.
- **Correspondence.** IBGE 2022 municipal codes are frozen. A municipality created after 2001 inside a selected region is merged with its parent(s) into
  a comparable area for all years, using the IBGE *divisão territorial* record. The merge list is written before yields are read.
- **R1-preferred (by distance).** This rule needs the PR mesh and the INE PY boundaries. A municipality enters if its centroid lies ≤ 100 km from the PY–BR border line, measured in EPSG:5880.
  Each municipality is assigned to the nearest of Concepción (PY-01), Amambay (PY-13), Canindeyú (PY-14) or Alto Paraná (PY-10). Sensitivities: 50 km
  and 150 km.
- **R1-fallback (by microregion).** This rule is used unless the author supplies the missing geometry **before PAM values are consulted**; it needs no polygons.
  - Membership comes from the IBGE localidades API (N9→N6 JSON lists; codes cross-checked against the PAM file).
  - Fixed assignment: MS 50009 Bodoquena → Concepción; MS 50010 Dourados → Amambay; MS 50011 Iguatemi → Canindeyú; PR 41022 Toledo and PR 41024 Foz do
    Iguaçu → Alto Paraná.
  - Known coarseness: Guaíra (Toledo) faces Canindeyú, and Dourados reaches > 150 km from the border. R1-preferred is run as a sensitivity once the
    geometry exists.
- **Valid set and aggregation.** A set is valid if it has ≥ 3 municipalities and ≥ 10,000 ha of mean training planted area. Otherwise the department is dropped and the drop is recorded.
  Set yield = Σ production / Σ area.
- **Coverage of PY departments.** Itapúa, San Pedro and Caaguazú do not border Brazil (Itapúa borders Argentina), so they are outside Q2 and the results do not cover them. Alto Paraguay fails project 42's support rule.
- **Calibration pairs (F4).** The other MS/PR microregions with ≥ 10,000 ha of soybean (training mean) are paired with each other. A pair is used if its centroid distance is within ±50%
  of the PY–BR pair distance and its area ratio is ≤ 3. These pairs give the concordance that real data reach at that distance and scale.
  Without the PR mesh, distances are measured on the MS mesh only, the pairs come from MS alone, and that limitation is recorded.

## 4. Climate exposure (Q3 and the drought check)

- **Rainfall.** CHIRPS v3.0 monthly, Dec `c`–Feb `c+1` sum, area-weighted over municipality polygons. This is feasible with `data/download/chirps.R` and the IBGE meshes.
- **Vegetation.** MODIS MOD13A3 v061 NDVI, Nov–Jan mean, reliability 0/1. This needs a new AppEEARS request.
- **Drought index.** SPEI-3 (February) needs ERA5-Land through CDS credentials. If they are unavailable, a standardized CHIRPS Dec–Feb anomaly is used on both sides.
- **Windows and masks.** Windows are the same as project 42's frozen PY windows. They are not re-optimized for MS/PR. A public MS/PR calendar check (Conab) is reported but changes nothing.
  No crop mask is used in the primary run. A MapBiomas pre-season soybean mask is a sensitivity.
- **Retrospective, not operational.** CHIRPS v3, the 1991–2020 normals and 2022 cartography were not available at early decision dates.

## 5. Secondary analyses

**Q2 — concordance (PAM vs MAG).**
- **Variable.** `ℓ_it = 100·Δlog y_it` minus the cross-unit mean in transition t, computed on each side.
- **Statistic.** `ρ_M` is the correlation between PY department `ℓ` and BR set `ℓ`. It uses transitions *into* seasons in `M` (from §1). It is also reported over all transitions.
- **Minimum relevant ρ.** `ρ_min = max(0.20, ½·ρ_cal)`, where `ρ_cal` is the median correlation of the BR–BR calibration pairs (§3) over the same transitions. The reason: an independent local
  measurement should show at least half the concordance that two real neighbouring regions show at that distance.
- **Inference.** A season-block bootstrap that resamples whole cross-sections in moving blocks of 2 transitions, giving a 90% interval. It is
  accepted only if the calibration simulation below passes.
- **Three-way rule.** If the interval lies wholly above `ρ_min`, that is **evidence of local concordance**. If it lies wholly below `ρ_min`, that is **concordance below the
  relevant minimum**. Any other result is **inconclusive**. Even a pass does not establish provenance; §1 does that.
- **Calibration simulation**, fixed now and run before the estimate is read:
  - The data-generating process draws BR set vectors `ℓ_BR,t` (full spatial vector per transition) by moving-block resampling of the observed PAM vectors (block 2).
  - It sets `ℓ_PY = ρ·ℓ_BR* + η`, where `η` is drawn as full PY vectors from the MAG residual distribution.
  - It keeps the actual `M` calendar and the actual number of departments, at ρ ∈ {0, ρ_min, 2ρ_min}. There are 2,000 replications.
  - Pass if the size at nominal 5% lies in [0.03, 0.08] and the 90% coverage lies in [0.85, 0.95]. Power at ρ_min is reported, not required.
  - If the simulation fails, Q2 is **descriptive only**: point estimates, no labels. No MDE is asserted before the simulation is run.

**Drought–yield check (descriptive, demoted from v1 (c)).**
- **Model.** `100·log y_it = α_i + δ_i t + β D_it (+ γ_t) + ε`, with `D = max(0, −SPEI3_Feb) ≥ 0`. **An adverse effect is β < 0.**
- **Estimation.** It is run on PY departments and on BR sets, pooled and with season FE, and stacked to obtain `Δβ = β^PY − β^BR`.
- **Inference.** Driscoll–Kraay and a moving-block (2-season) wild bootstrap. The estimates are labelled exploratory.
- **Equivalence.** It is declared only if the 90% interval of `Δβ_FE` lies wholly inside ±6, a margin fixed now at about one third of project 10's pooled 17.9. Non-equivalence is declared if the interval excludes 0.
  Any other result is inconclusive.

**Q3 — cost of choosing on reallocated yields (out of sample).**
- **Units and versions.**
  - Units: eligible BR municipalities (primary) and microregions.
  - Actual PAM versus pseudo-PAM λ. The pseudo version keeps the annual regional totals of production and planted area and moves each unit's share toward its base share:
    `s^λ_jt = (1−λ) s_jt + λ s_j,base`, with base = PAM 2008 (sensitivity: mean 2008–2010).
  - λ ∈ {1, 0.5}. λ = 0.5 is the partial reallocation requested in the design review.
- **Contracts.** Rainfall, NDVI, combined 15+15, and a **uniform** national contract. The uniform contract pays the same to all units when the exposure-weighted regional
  standardized Dec–Feb rainfall is ≤ its training 1/3 quantile.
- **Exposure weights and budget.** Exposure weights are training-mean planted areas. Every contract is scaled so that its exposure-weighted mean training payout = 10.
- **Choice, made before evaluation.** On each version, the contract is chosen with the lowest exposure-weighted mean uncovered loss in bad *training*
  seasons. A bad season is one where the exposure-weighted mean L ≥ 10% on that version.
  - Tie (< 0.05 points): the simpler contract in the order uniform < rainfall < NDVI < combined.
  - Sensitivity: an expanding window that chooses for season s using seasons < s only, starting at 6 seasons.
- **Evaluation.** Both choices are evaluated on the **same actual-PAM losses** and on the **same bad evaluation seasons defined with actual PAM** (PAM 2017–2025):
  - `ΔU = U(choice on pseudo) − U(choice on actual)`, in points of sum insured. It can take either sign.
  - Contract switches are reported separately, together with the apparent (pseudo) versus true (actual) value of localization, `U_uniform − U_best local`.
- **Materiality** (ΔU is the criterion):
  - **material** if mean ΔU in bad seasons is ≥ 0.5 points;
  - **immaterial** if it is ≤ 0.25 points in absolute value;
  - **inconclusive** otherwise.
- **Small sample.** About 4 bad seasons are expected. Without ties, the minimum one-sided sign-test p is 0.0625, so Q3 is a pre-specified magnitude statement with per-season
  values, not a test.
- **Replication.** A held-out replication on MS/PR soybean microregions outside the study set is reported with identical rules.

## 6. Threats

- **PAM is itself an estimate.** It comes from municipal committees and informants, so spatially correlated errors pass any repeated-value filter. PAM's own allocation diagnostic
  (the relative-range screen) is reported as context: municipality-years equal to the previous year, and equal to the microregion mode. It is no longer a hard gate.
- **Different agronomy.** Cross-border differences in agronomy, phenology and shock intensity bias Q2 toward low ρ. The calibration pairs partly measure this.
- **2021/22.** Every Q2 and Q3 result is reported with and without 2021/22, without recalibration. §1 is unaffected, because it is deterministic by season.
- **Season selection.** `M` depends on MAG only and is fixed by §1 before PAM is read.
- **Multiplicity.** §1 is primary. Q2, Q3 and the drought check are secondary, with no adjustment, and are labelled exploratory.

## 7. Deliverables and acceptance

R, base R + project `renv`. `sf`, `terra` and `exactextractr` stay optional, as in `data/download/`. The bootstraps and the simulation are written in base R.

```
validation/SPEC_pam_validation.md, DEVIATIONS.md
validation/R/{q1_mag_reconstruction,pam_ingest,br_units,exposure_br,q2_concordance,q2_simulation,drought_check,q3_reallocation}.R
validation/run_validation.R          order: q1 -> (stamp) -> pam_ingest -> br_units -> q2_simulation -> q2 -> drought -> q3
validation/data/{raw,geo}/           untouched downloads; data/derived/{pam_soy_municipality,br_units}.csv (long format + SHA-256 in MANIFEST)
results/validation/tables/{q1_mag_reconstruction,q2_*,drought_check,q3_reallocation,decision_summary}.csv
tests/testthat/test-validation.R
```

Acceptance:
1. `q1` runs without PAM and reproduces the anchored ratio diagnostic. Its output is committed **before** `pam_ingest` runs.
2. Synthetic tests: an exact allocation is classified ALLOCATION; a perturbation of one large department by 5% is PARTIAL; independent draws are OWN MEASUREMENT.
3. The pseudo-PAM conserves annual totals to 1e-9, and λ = 1 gives zero relative range.
4. Payouts are identical across versions, and the choice uses training seasons only (asserted).
5. Every source is recorded with URL, version, publication and download date, licence status and SHA-256.
6. `decision_summary.csv` has one row per question, with its label and its variant without 2021/22.
7. The project 42 parity check is unchanged.

## 8. Changes from v1 (design review)

| Finding | Status | How / why |
|---|---|---|
| F1 PAM concordance does not identify provenance | **Incorporated** | New primary §1: reconstruction of the allocation from totals and census-anchor shares, with A and Q tested separately within rounding tolerance. PAM is demoted to Q2, with a justified `ρ_min` and a three-way rule. The v1 statistic `S` is dropped. |
| F1 cross-check against CAN tables | Partly | Anchors are MAG's census-marked seasons. Checking them against the CAN PDFs is deferred, because they are not in the repo. |
| F2 permutation within transitions and unjustified MDE | **Incorporated** | The permutation is replaced by a moving-block season bootstrap, accepted only after a pre-specified simulation of size, coverage and power. Otherwise the result is descriptive. The MDE claim is removed. |
| F2 sign in (c) and equivalence margin | **Incorporated** | β < 0 is adverse. Equivalence requires the interval to lie within ±6. (c) is demoted to a descriptive check. |
| F2 Webb by season ignores serial dependence | **Incorporated** | Moving-block wild bootstrap plus Driscoll–Kraay, labelled exploratory. |
| F3 choice out of sample, objective, weights, tie-break, budget | **Incorporated** | Training choice (expanding window as sensitivity), with fixed weights, tie-break and budget, evaluated on the same actual losses and bad seasons. ΔU is the criterion and switches are reported apart. Minimum sign-test p = 0.0625 is acknowledged. |
| F3 partial reallocation, held-out replication | **Incorporated** | λ = 0.5, plus a held-out microregion replication. |
| F4 year mapping, safrinha, DERAL, windows | **Incorporated** | Verification via the PAM notes and DERAL, with the 10% flag rule. Windows are frozen to project 42's. CAN 2022 zafriña share of 16.8% is stated. |
| F4 MAG denominator; planted and harvested area; total losses | **Incorporated** (check open) | Both denominators, with priority fixed per question. Total losses are kept on planted area. The MAG definition is left to the author. |
| F4 calibration with BR pairs | **Incorporated** | BR–BR pairs at similar distance and scale set `ρ_cal`. |
| F5 full-period missing exclusion | **Incorporated** | Eligibility now uses training information only. Evaluation missings are kept and reported. |
| F5 correspondence, coverage, symbols, priorities, provenance | **Incorporated** | §2–§3 and acceptance 5. |
| F5 external timestamp before PAM values | **Incorporated** | The author chooses the medium. The local commit hash is the interim timestamp. |
| F5 operational availability of normals and data | Discarded as a requirement | The exercise is declared retrospective (§4). Real-time availability would need archived vintages that are not public for CHIRPS v3. |
| v1 PAM gate (a) as a hard stop | Discarded | The review notes that repeated-value filters miss correlated errors. Kept as context, not as a gate. |
