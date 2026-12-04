# Column dictionary

All tables are UTF-8 CSV with a header row; missing values are empty cells in
`results/tables/` and `NA` in `data/derived/`. Logical values are `TRUE` or
`FALSE`. Percentages are percentage points of a hypothetical unit sum
insured. `season_start` is the first calendar year of campaign `c/c+1`;
`season_label` is the published-style label, e.g. `2018/19`.

Contract codes: `no_cover` (no payout), `rain_dec_feb` (standardized
December–February CHIRPS rainfall at or below its trigger, gross payout 30),
`ndvi_nov_jan` (standardized November–January MODIS NDVI at or below its
trigger, gross payout 30), `combined_15_15` (15 per triggered signal).

## Input files (`data/derived/`)

The MAG, CHIRPS and MODIS files share one long format. Values and labels are
kept as in the source files (Spanish), except for the removal of a local
directory prefix in `archivo_origen`.

| Column | Meaning |
|---|---|
| `fecha` | Date. MAG: July 1 of the campaign's starting year. CHIRPS/MODIS: first day of the month. |
| `id_geo` | Department code `PY-NN` (INE code; `PY-00` is Asunción). |
| `nivel_geo` | Geographic level; always `departamento` here. |
| `variable` | `soja_rendimiento` (soybean yield), `soja_superficie` (soybean area), `precipitacion` (monthly precipitation), `modis_ndvi` (monthly NDVI). |
| `valor` | Value in `unidad`. |
| `unidad` | `kg/ha`, `ha`, `mm`, or `indice` (NDVI, dimensionless). |
| `fuente` | Publisher label; "agregado propio" marks a departmental aggregate computed from gridded data. |
| `frecuencia` | `campania` (crop campaign) or `mensual` (monthly). |
| `periodo_publicado` | Period as published (MAG campaign label with any mark, e.g. `2008/09**`; CHIRPS `YYYY.MM`). |
| `flag` | Source qualifications: `marcaX=<note>` for a mark in the sheet and its note, `celda_vacia` (empty cell), `ningun_valor(-)` (cell holds "-"), `texto_no_numerico:<text>`; several joined with `; `. |
| `archivo_origen` | Provenance: file (and for MAG, workbook sheet and cell `R<row>C<col>`). |

`calendar_soy_zafra.csv`: `cultivo`, `temporada` (crop and season), `etapa`
(`siembra` planting, `cosecha` harvest), `mes_inicio`/`parte_inicio` and
`mes_fin`/`parte_fin` (start and end month and part of month), `cruza_anio`
(window crosses the calendar year), `fuente`, `documento`, `pagina`,
`sha256_documento` (abbreviated hash of the report), `cita_textual` (verbatim
quotation), `nota`.

`data/MANIFEST.csv`: `input` (role), `file`, `rows`, `sha256` (of the derived
file), `source_file`, `source_rows`, `source_sha256` (of the full long-format
file the derived file was selected from), `url`, `license`, `citation`.

## Result tables (`results/tables/`)

**metrics_summary.csv** and **sensitivity_excl_2021_22.csv** (one row per
universe × contract)

| Column | Meaning |
|---|---|
| `universe` | `all` / `bad` evaluation campaigns; `all_excl_2021_22` / `bad_excl_2021_22` in the sensitivity. |
| `contract` | Contract code. |
| `n_dept_season` | Department-campaigns in the universe. |
| `n_seasons` | Distinct campaigns. |
| `mean_loss_pct` | Mean hypothetical loss `L`. |
| `mean_payout_pct` | Mean payout. |
| `mean_uncovered_loss_pct` | Mean of `U = max(L − payout, 0)`; primary estimand in the `bad` universe. |
| `reduction_E_L2_pct` | `100 × (1 − E[U²]/E[L²])`. |
| `rmse_payout_minus_loss_pct` | RMSE of payout − `L` (secondary diagnostic). |
| `mean_payout_no_loss_pct` | Mean payout where `L = 0` (empty if none). |
| `total_payout_no_loss` | Sum of payouts where `L = 0`. |
| `tail_loss_total` | Sum of `L` where `L ≥ 20`. |
| `tail_uncovered_loss_total` | Sum of `U` where `L ≥ 20`. |
| `tail_uncovered_share_pct` | `100 × tail_uncovered_loss_total / tail_loss_total`. |

**evaluation_panel.csv** (department-campaign × contract, evaluation sample):
`geo_id`, `season_start`, `season_label`, `area_ha` (published area),
`yield_kg_ha` (published yield), `counterfactual_yield_kg_ha` (training trend
prediction `y*`), `loss_pct` (`L`), `bad_season`, `contract`, `payout_pct`,
`uncovered_loss_pct` (`U`).

**metrics_by_season.csv** (contract × campaign): `contract`, `season_start`,
`season_label`, `bad_season`, `n` (departments), and the area-weighted means
`weighted_mean_loss_pct`, `weighted_mean_payout_pct`,
`weighted_mean_uncovered_loss_pct`.

**season_classification.csv**: `season_start`, `season_label`,
`n_departments`, `weighted_mean_loss_pct` (area-weighted mean `L`), `is_bad`
(`weighted_mean_loss_pct ≥ 10`).

**contract_calibration.csv**: `contract`, `mean_gross_payout_train` (mean
gross payout in training), `budget_scale` (`10 / mean_gross_payout_train`),
`target_mean_payout` (training mean of the scaled payout; 10),
`max_normalized_payout` (largest possible scaled payout).

**contract_parameters.csv**: `parameter`, `value`. Parameters: `train_start`,
`train_end`, `eval_start`, `eval_end` (starting years), `trigger_quantile`
(1/3), `rain_threshold_z`, `ndvi_threshold_z` (trigger thresholds on the
standardized scale), `target_mean_budget` (10).

**department_support.csv**: `geo_id`, `n_valid_train` (training campaigns
with complete data), `included`, `reason` (`nine_training_seasons` or
`incomplete_training_history`).

**yield_trends.csv**: `geo_id`, `intercept`, `annual_slope` (kg/ha per year,
OLS on the starting year), `n_train`.

**index_normalization.csv**: `variable` (`rain_mm_dec_feb`, `ndvi_nov_jan`),
`geo_id`, `train_mean`, `train_sd` (training mean and standard deviation used
for the z-scores).

**row_accounting.csv**: `step`, `n`. Steps: `mag_rows_full_source` (rows of
the full MAG long-format file, carried from `data/MANIFEST.csv`),
`mag_soy_department_selected_book` (rows of the selected workbook),
`mag_duplicates_collapsed` (always 0: duplicates stop the run),
`panel_with_climate`, `train`, `eval`, `bad_seasons`.

**calendar_validation.csv**: `window`, `status`
(`month_overlap_with_harvest_dec_mar_not_contained` or
`early_signal_nov_jan_not_certified_stage`), `source` (calendar document).
The first status means that December–February overlaps the harvest months
but is not contained in the harvest window: the harvest starts in late
December while the rainfall index sums all of December (see
`docs/methodology.md`, Part B, "Calendar check"). Until v1.0.0 the label was
`contained_in_published_harvest_dec_mar`.

### Post-hoc diagnostics (v1.1.0; not part of the pre-specified contract)

**mag_allocation_diagnostics.csv**: one row per variable (`yield_kg_ha`,
`area_ha`) and pair of consecutive campaigns: `variable`, `from_season`,
`to_season`, `to_season_start`, `n_departments` (departments of the selected
workbook with positive values in both campaigns), `min_ratio`, `max_ratio`
(department ratios of the published value to its previous value),
`dispersion_rel_range` (`max_ratio / min_ratio - 1`), `common_factor`
(dispersion below `common_factor_tol`, 0.01), `exact_common_factor`
(dispersion below 1e-9), `common_factor_tol`. A flag describes the published
numbers; it does not establish how they were produced.

**mag_allocation_advantage.csv**: decomposition of the combined contract's
margin over rainfall on the primary estimand. `level` (`season`, `mark`,
`total`), `season_label`, `inbound_yield_common_factor`, `all_cells_flag_1`
(every yield and area cell of the included departments carries the publisher
mark "(1)"), `mark` (`inbound_common_factor`: the inbound yield transition is
flagged as a common factor; `flag_1`; `rest`; `all`), `n_dept_season`,
`advantage_contribution_pp` (percentage points of the sum insured; season
rows add up to the margin), `share_of_advantage_pct`.

**sensitivity_loss_benchmark.csv**: primary estimand under alternative loss
benchmarks, payouts and the 10% threshold fixed. `benchmark`
(`linear_trend`, `train_mean`, `train_mean_last5`, `train_median`,
`linear_trend_excl_drought`; all estimated on training seasons only),
`training_seasons_excluded` (training seasons whose yield carries the
publisher drought mark, last benchmark only), `n_bad_seasons`,
`bad_seasons`, `n_dept_season`, `contract`, `mean_loss_pct`,
`mean_uncovered_loss_pct`, `area_weighted_mean_uncovered_loss_pct`
(weighted by published harvested area).

**mag_source_selection.csv**: `selected_source`, `selected_rows`,
`excluded_source`, `reason`.

**input_manifest.csv**: `role`, `file`, `rows`, `sha256` of the inputs used
in the run. **session_info.txt**: R session information of the run.
