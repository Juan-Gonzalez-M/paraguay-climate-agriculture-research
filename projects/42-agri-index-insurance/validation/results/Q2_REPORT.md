# Q2 — concordance of MAG department yields with IBGE PAM (SPEC v2 §5)

Run 2026-12-01 20:46–20:50 -03. Code: `validation/code/q2_0{1..4}_*.R` + `q2_common.R`, in that order (`Rscript --vanilla`, from the project root).
Choices and deviations: `validation/DEVIATIONS.md`, entries 20:46 (before), 20:48 (after ρ_cal, before ρ_M) and 20:50 (after ρ_M).

**Result: descriptive only. The calibration simulation failed, so no label is assigned.**

## Inputs
- PAM 1612 JSON, SHA-256 `6788b4f4…0d30786` verified; 478 municipalities, 2001–2025; symbols `-` 3,495, `...` 68.
- Membership: IBGE localidades API (2026-12-01; completeness not independently verified), 11 MS microregions + PR 41022, 41024 = 111 municipalities; 111/111 codes and names found in PAM; MS 79/79. Other PR microregions not fetched (calibration is MS-only without the PR mesh).
- Post-2001 municipalities: Figueirão (2003) and Paraíso das Águas (2003; first PAM value 2013), both outside the study sets. Merged with their parents into AMC-MS-1 (`data/pam_merge_list.csv`). Parents come from pt.wikipedia, not the IBGE DTB (IBGE cidades returned 403): **unverified**.
- Year mapping PAM t ↔ season (t−1)/t: **not verified** against the PAM notes or DERAL; the second-crop flag was not applied.

## BR sets (R1-fallback by microregion; eligibility uses PAM 2008–2016 only)
| PY department | BR set | eligible / members | eligible training ha | min coverage | valid |
|---|---|---|---|---|---|
| PY-01 Concepción | 50009 Bodoquena | 4 / 7 | 47,688 | 1.00 | yes |
| PY-13 Amambay | 50010 Dourados | 15 / 15 | 1,088,077 | 1.00 | yes |
| PY-14 Canindeyú | 50011 Iguatemi | 16 / 16 | 179,497 | 0.97 | yes |
| PY-10 Alto Paraná | 41022 Toledo + 41024 Foz | 32 / 32 | 656,783 | 1.00 | yes |

## PAM context diagnostic (§6, eligible units of all valid sets)
- Municipality-years equal to the previous year: planted area 13.5%, production 1.2%, yield 5.0% (n ≈ 2,105).
- Relative-range screen (max/min − 1 of municipal ratios, 7 sets × 24 transitions): 0 of 168 below 1% for area and for yield; minimum 0.013 (area) and 0.017 (yield), median 0.43 and 0.59. PAM shows no common-factor allocation at municipal level.

## Calibration (MS mesh only)
- Candidate MS microregions ≥ 10,000 ha: 50003, 50004, 50005, 50008. 50005 is left with 2 units after the merge, so 3 are valid. Of 3 pairs, 1 passes the distance (±50% of the PY–BR distances 87–188 km) and area-ratio (≤ 3) rules: 50003–50004 (228 km).
- **ρ_cal = 0.948** (one pair, 6 transitions); **ρ_min = max(0.20, ρ_cal/2) = 0.474**. With external demeaning (sensitivity, 20:48 entry): ρ_cal = 0.988, ρ_min = 0.494.
- Limits: PY distances use approximate department points from es.wikipedia (no PY polygons); Alto Paraná is excluded from the distance reference (no PR mesh). With 3 calibration units, demeaning induces mechanical negative correlation between pairs (the two rejected pairs: −0.99, −0.98).

## Calibration simulation (2,000 reps, run before ρ_M; `q2_simulation.csv`)
| calendar | true ρ | coverage 90% | P(CI wholly above ρ) | P(CI wholly below ρ) | mean ρ̂ |
|---|---|---|---|---|---|
| M | 0 | 0.65 | 0.16 | 0.19 | 0.00 |
| M | ρ_min | 0.52 | 0.45 | 0.03 | 0.60 |
| M | 2ρ_min | 0.50 | 0.47 | 0.04 | 0.95 |
| M without 2021/22 | ρ_min | 0.45 | 0.51 | 0.04 | 0.63 |

**FAIL**: coverage is far below [0.85, 0.95] and the "above" rate at ρ_min is 0.45. Power reported for the record: P(CI above ρ_min | 2ρ_min) = 0.96. With 6 transitions, a 2-block bootstrap cannot represent the sampling variability, and the pooled ρ̂ is biased upward under heavy-tailed shocks.

## ρ (point estimates only; `q2_rho.csv`, points in `q2_ell_points.csv`)
| yield | calendar | transitions | ρ | PY-01 | PY-13 | PY-14 | PY-10 |
|---|---|---|---|---|---|---|---|
| harvested (primary) | into M | 6 | **0.471** | 0.24 | 0.87 | 0.57 | 0.50 |
| harvested | into M, without 2021/22 | 5 | **0.184** | −0.15 | 0.65 | −0.41 | 0.30 |
| harvested | all | 17 | 0.306 | 0.12 | 0.59 | 0.39 | 0.29 |
| harvested | all, without 2021/22 | 15 | 0.101 | −0.02 | 0.41 | −0.14 | 0.18 |
| planted | into M / without 2021/22 | 6 / 5 | 0.485 / 0.189 | | | | |

Reading (exploratory): ρ_M sits at ρ_min with 2021/22 and well below it without that season. Only Amambay–Dourados is consistently concordant. Because the calibration failed, none of this is a test result.

## Not done
- Drought–yield check: skipped. No drought index for BR municipalities exists in the repo (no CHIRPS or SPEI for MS/PR).
- R1-preferred (distance rule): needs the PR mesh and the PY polygons.
- DERAL second-crop share, PAM year-mapping notes, the IBGE DTB merge record, and the MAG denominator definition.
