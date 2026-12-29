# Paraguay climate and agriculture research

**Preliminary and exploratory research in progress.** Results are retrospective and descriptive, can change, and are not an official statistic of any institution.

The views expressed are those of the author and do not necessarily reflect those of the Central Bank of Paraguay.

## Main finding

### [10 — Drought, Heat and Soybean Yields in Paraguay: What the Departmental Data Can and Cannot Show](projects/10-soybean-drought-yield/)

- **Question.** How strongly are drought and extreme heat in the main soybean
  season associated with yields across departments, and does that association,
  estimated on earlier seasons only, reduce the error of a retrospective
  prediction of later seasons given their observed climate?
- **Who it is for.** Economists and analysts who follow the harvest and want to
  know how much weight a drought index can carry in a yield estimate.
- **Result.** Over 240 department–seasons (2007/08–2024/25), each unit of
  December–February SPEI-3 below zero goes with yields lower by 17.9 (100 × log
  yield, about 16%), approximate 95% interval [8.9; 26.8]. With season fixed
  effects the slope falls to 5.7 [−2.0; 13.4], and it is also sensitive to
  which seasons enter the sample; the design does not identify the effect of
  drought. Given each season's observed climate (not a forecast), a
  drought-and-heat model lowers total RMSE from 32.4 to 28.6, but the 2021/22
  season explains that gain: without it the error is 27.1 for the no-climate
  baseline and 28.2 for the model.
- **Read.** [Research Brief](projects/10-soybean-drought-yield/paper/note.pdf) ·
  [slides](projects/10-soybean-drought-yield/slides/slides.pdf) ·
  [project README](projects/10-soybean-drought-yield/)

### [42 — Rain, Vegetation, or Both? What a Backtest of Parametric Index Contracts Can Distinguish for Paraguayan Soybean](projects/42-agri-index-insurance/)

- **Question.** With an equal training budget, does a parametric contract
  triggered by rainfall, by satellite-measured vegetation, or by both leave
  less soybean loss uncovered in bad seasons?
- **Who it is for.** Those who would design or supervise an index insurance
  product, and anyone who plans to evaluate one on the official departmental
  yields.
- **Result.** On the published departmental series, in this sample and with
  this loss measure, the three contracts cannot be told apart with confidence.
  The combined contract nominally leaves the least loss uncovered, but 59% of
  its lead over rainfall comes from two seasons whose departmental yields
  largely reproduce the pattern of an earlier season, and the rest from a
  single season based on a farm survey. The contribution is a diagnosis of the
  series and a reproducible evaluation framework, not evidence for any index.
- **Read.** [Research Brief](projects/42-agri-index-insurance/paper/note.pdf) ·
  [slides](projects/42-agri-index-insurance/slides/slides.pdf) ·
  [project README](projects/42-agri-index-insurance/)

### [43 — Drought or Low River? Soybean Harvests and the Paraguay River since 1981](projects/43-drought-low-river/)

- **Question.** How often have severe droughts and low-river spells coincided,
  and in those years did the soybean harvest disappear or only wait?
- **Who it is for.** Those who read trade and growth figures in a bad year and
  need to judge how much of an export loss may return in the next one.
- **Result.** Under the main definitions, both severe droughts since 1981 (2012
  and 2022) came with a low Paraguay River at Asunción, while the river ran low
  seven times without a drought. The coincidence of 2012 depends on how a low
  river is defined; that of 2022 does not. In both drought years the harvest
  fell by about half, and grain exports over twelve months, relative to that
  year's production, do not point to a large postponement. The evidence is
  descriptive and rests on two episodes; a postponement cannot be ruled out or
  measured.
- **Read.** [Research Brief](projects/43-drought-low-river/paper/note.pdf) ·
  [slides](projects/43-drought-low-river/slides/slides.pdf) ·
  [project README](projects/43-drought-low-river/)

## What it does

Version 1.1.0 (23 December 2026); what changed is in [`CHANGELOG.md`](CHANGELOG.md).

This repository holds three separate projects on weather, rivers and soybean in
Paraguay, a small, open, partially dollarized economy whose output and exports
depend heavily on rain-fed soybeans. They share a theme and some public data,
but each has its own question, its own readers and its own result, and each can
be read alone. Projects move to their own repositories as they mature, as the climate and inflation line already has (Working Paper, linked below).

## What is in the repository

| Project | Status | In this repository |
|---|---|---|
| 10 — Drought, heat and yields | research brief (preliminary, in progress) | code, input filters, results, Research Brief and slides, Spanish research record |
| 42 — Index insurance | research brief (preliminary, in progress) | code, input filters, results, Research Brief and slides, tests on synthetic data, a validation of the yield series |
| 43 — Drought or low river | research brief (preliminary, descriptive) | derived outputs, R scripts of the exploration, Research Brief and slides |

Related lines of work, not in this repository:

- **Climate and inflation risk.** Working Paper in its own repository,
  [paraguay-climate-inflation](https://github.com/Juan-Gonzalez-M/paraguay-climate-inflation),
  with its code and replication.
- **ENSO, climate and economic activity.** In progress, description only: local
  projections of activity and departmental yields on ENSO phase, with HAC
  inference and permutation-based corrections, and a probabilistic evaluation
  of published ENSO forecast probabilities.
- **River levels, hydropower and activity.** In progress, description only:
  descriptive associations, with multiple-testing control, between river levels
  and flows, hydroelectric generation and quarterly output. No causal claim is
  made. It is separate from project 43, which looks at soybean only.

The wider agenda is described in
[paraguay-research-agenda](https://github.com/Juan-Gonzalez-M/paraguay-research-agenda).

Project 42 was first released as its own repository,
[paraguay-agri-index-insurance](https://github.com/Juan-Gonzalez-M/paraguay-agri-index-insurance),
where its v1.0.0 remains; it has lived here since 2026-11-29.

## Reproduce

Project 10 (R with base packages, Python 3 with NumPy):

```sh
cd projects/10-soybean-drought-yield
sh run_all.sh results/_runs/check
python3 src/check_parity.py --release results/_runs/check results
```

Project 42 (R; the analysis uses base R only):

```sh
cd projects/42-agri-index-insurance
Rscript --vanilla run_all.R        # inputs check, analysis, results/, Python verifier
Rscript -e 'renv::restore()'       # once: installs testthat
LANG=en_US.UTF-8 Rscript -e 'testthat::test_dir("tests/testthat")'   # needs a UTF-8 locale
bash paper/build.sh                # Research Brief and slides from results/
```

Project 43 (Python with pandas and matplotlib, latexmk with Beamer):

```sh
cd projects/43-drought-low-river
sh run_all.sh                      # numbers, tables, figures, Research Brief and slides
```

The timeline figure of project 43 plots monthly river levels that are not
redistributed; without them the published figure is kept as it is and
everything else is rebuilt.

`sh run_all.sh 10 --check` or `sh run_all.sh 42 --check`, from the root, verify
a project without rebuilding it. `bash tests/check_public_safety.sh` runs the
pre-publication safety check of the whole repository. Full requirements and
outputs are in each project README.

## Data

- Every input was published by its source; licence status is recorded per
  source in [DATA_SOURCES.md](DATA_SOURCES.md) ("not verified" where the terms
  could not be confirmed, as for the INE boundaries and the river levels; the
  MAG data are public information licensed for redistribution with attribution
  by Decree 4064/2015).
- Reproduction starts from the published derived files, which projects 10 and
  42 fix by SHA-256 in their `data/MANIFEST.csv`. An audit of those files from
  the original sources has a narrower scope with this release, because some
  requests, geometry, weights and code are not included (listed in
  [DATA_SOURCES.md](DATA_SOURCES.md)).
- Raw files and rasters are not redistributed, and neither are the daily or
  monthly river levels of project 43. Projects 10 and 42 ship small row filters
  of department-level files; each keeps its own self-contained copy of the
  inputs it uses, including the MAG yields that both use.
- Validation is by the author: for project 10 a computational
  re-implementation in Python of its aggregate out-of-sample metrics, and for
  project 42 an independent Python re-computation of its contracts, payouts,
  losses and headline metrics, plus `testthat` tests on synthetic data.

## Repository structure

`projects/NN-slug/` one folder per project, each with `README.md`, `run_all.sh` (or `run_all.R`), `src/` code, `data/`, `paper/`, `slides/` and `docs/`, plus `results/` (projects 10 and 42) and `tests/` and `validation/` (project 42) · `tests/` repository-wide pre-publication safety check · `run_all.sh` entry point that delegates to a project · `DATA_SOURCES.md` · `CHANGELOG.md` · `CITATION.cff` · `LICENSE`.

## Citation and licence

The MIT licence ([LICENSE](LICENSE)) covers the code and the author's own
text. It does not relicense the sources: the input filters in each project's
`data/derived/` and the results derived from them remain subject to their publishers' terms
(see [DATA_SOURCES.md](DATA_SOURCES.md); the MAG data are public information
that article 38 and Annex II of Decree 4064/2015, which regulates Law
5282/2014, license for transformation and redistribution with attribution:
<https://informacionpublica.paraguay.gov.py/public/decreto_4064.pdf>,
<https://www.bacn.gov.py/leyes-paraguayas/3013/ley-n-5282-libre-acceso->; this repository is not endorsed by the MAG). Cite with [CITATION.cff](CITATION.cff).

## Use of AI tools

AI tools assisted with writing and reviewing the code and documentation. All reported results were verified against scripted outputs, and the analysis, interpretation and conclusions are the author's own.
