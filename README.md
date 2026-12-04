# Paraguay climate and agriculture research

> **Preliminary and exploratory research in progress.** Results may change; projects move to their own repositories as they mature, as the climate and inflation line already has (Working Paper, linked below).

**Main result (project 10, preliminary).** Over 240 department–seasons
(2007/08–2024/25), each unit of December–February SPEI-3 below zero is
associated with soybean yields lower by 17.9 (100 × log yield, about 16%),
approximate Driscoll–Kraay 95% interval [8.9; 26.8] with only 18 seasons. The
reading is a pooled association that attenuates with season fixed effects, 5.7
[−2.0; 13.4]: its magnitude and precision are sensitive to campaign controls
and sample selection, and the design does not identify the effect of drought.
The pooled slope is also sensitive to which seasons enter the sample: across
the sample restrictions documented in the project README it ranges from 4.3
[−11.6; 20.1] to 17.3 [8.8; 25.9]; with season fixed effects none of them
shows a detectable association, and in adjacent-season differences the slope
is fragile to which pairs are dropped. The data cannot tell a loss of
precision from a weaker association. In a
retrospective expanding-window evaluation that uses each season's observed
climate (not a forecast), the drought-and-heat model lowers total RMSE from
32.4 to 28.6, but the 2021/22 census campaign, also a break in the MAG yield
series (census data, departments entering the panel), explains the gain:
leaving that season out, the aggregate RMSE is 27.1 for the no-climate
baseline and 28.2 for the model, although the model wins in 6 of those 10
seasons and the aggregate loss comes from the first two target seasons
(without 2014/15, 2015/16 and 2021/22: 24.7 for the model, 29.1 for the
baseline). Across all 11 target seasons the median production error is 11.3%
for the model and 7.7% for the baseline. The climate exposures cannot be
rebuilt from source with this release. Details and the remaining sensitivities are in the [project
README](projects/10-soybean-drought-yield/).

**Project 42, index insurance for soybean (preliminary; moved here from its
own repository with v1.1.0).** A retrospective backtest of three
hypothetical parametric contracts (rainfall, vegetation, both) for
departmental soybean losses. The result is methodological, not a positive
finding for any contract: in several evaluation seasons the published MAG
departmental yields have no spatial variation of their own (all departments
move by the same, or almost the same, factor from an earlier season), and
the nominal advantage of the combined contract comes from such seasons and
from a season with an unexplained publisher mark. The MAG's 2013/14
statistical summary states that the departmental breakdown uses weights
from the 2008 agricultural census (CAN 2008); that this produces the common
factor is our reading, not the publisher's. With this series the
evaluation cannot tell the contracts apart with confidence; the contribution
is the diagnosis of the series and a reproducible evaluation framework.
Figures and details in the [project
README](projects/42-agri-index-insurance/).

Research on how weather, ENSO and river conditions relate to crop outcomes,
consumer prices and activity in Paraguay, a small, open, partially dollarized
economy whose output and exports depend heavily on rain-fed soybeans. The
projects report their estimates with approximate small-sample inference and
retrospective out-of-sample checks, and state where the design does not
support a causal reading. The wider research agenda is described in
[paraguay-research-agenda](https://github.com/Juan-Gonzalez-M/paraguay-research-agenda).

| Project | Question | Status | In this repository |
|---|---|---|---|
| [10 — Drought, heat and departmental soybean yields](projects/10-soybean-drought-yield/) | How strongly are drought and extreme heat in the critical window of the main soybean season associated with departmental yields, and does the association, estimated on earlier seasons only, reduce the error of a retrospective prediction of later seasons given their observed climate? | in progress | code, input filters, results, Research Brief and slides (`paper/`, `slides/`), Spanish research record |
| [42 — Rain, vegetation, or both? Index insurance for Paraguayan soybean](projects/42-agri-index-insurance/) | How much soybean loss would a simple parametric contract on rainfall, vegetation or both have left uncovered, and can the published departmental yields tell the contracts apart? | preliminary, in progress (v1.1.0; v1.0.0 in its original repository) | code, input filters, results, Research Brief and slides (`paper/`, `slides/`), tests on synthetic data, safety check |
| ENSO, climate and economic activity | Do activity and crop yields respond non-linearly to ENSO phase, and do published ENSO forecast probabilities carry information? | in progress | description only |
| [Climate and inflation risk](https://github.com/Juan-Gonzalez-M/paraguay-climate-inflation) | Does climate and ENSO information improve forecasts of the distribution of twelve-month inflation and of its upper tail? | Working Paper, in its own repository | link only |
| River levels, hydropower and activity | How are river levels and flows related to hydroelectric generation and quarterly output? | in progress | description only |

## Projects described without code

**ENSO, climate and economic activity.** Local projections with HAC
inference and permutation-based corrections for the response of activity and
departmental yields to ENSO phase, and a probabilistic evaluation (Brier
score, calibration) of published ENSO forecast probabilities. Code will be
added when it no longer depends on the author's private data tree.

**Climate and inflation risk.** Released as a Working Paper in its own
repository,
[paraguay-climate-inflation](https://github.com/Juan-Gonzalez-M/paraguay-climate-inflation),
with its code and replication; its results are not part of this repository.

**River levels, hydropower and activity.** Descriptive HAC associations,
with multiple-testing control, between river levels and flows, hydroelectric
generation and quarterly output. No causal claim is made. Code will be added
when the redistribution terms of its sources have been checked.

## Conventions

- Every input is public; licence status is recorded per source in
  [DATA_SOURCES.md](DATA_SOURCES.md) ("not verified" where the terms could not
  be confirmed; the INE terms are not verified at dataset level; the MAG data are public
  information licensed for redistribution with attribution by Decree
  4064/2015).
- Reproduction starts from the published derived files fixed by each
  project's `data/MANIFEST.csv`. An audit of those files from the original
  sources has a narrower scope with this release, because some requests,
  geometry, weights and code are not included (listed in
  [DATA_SOURCES.md](DATA_SOURCES.md)).
- Raw files and rasters are not redistributed. Projects 10 and 42 ship small
  row filters of department-level files, with SHA-256 checksums in each
  project's `data/MANIFEST.csv`. Each project keeps its own self-contained
  copy of the inputs it uses, including the MAG yields that both use; the
  copies are not deduplicated.
- I used AI tools to help review the code and verified the reported results
  against scripted outputs.
- Validation is by the author; for project 10 a
  computational re-implementation in Python of its aggregate out-of-sample
  metrics, and for project 42 an independent Python re-computation of its
  contracts, payouts, losses and headline metrics, plus `testthat` tests on
  synthetic data.

## Reproduce

```sh
cd projects/10-soybean-drought-yield
sh run_all.sh results/_runs/check
python3 code/check_parity.py --release results/_runs/check results
```

Project 42 (R; the analysis uses base R only):

```sh
cd projects/42-agri-index-insurance
Rscript --vanilla run_all.R        # inputs check, analysis, results/, Python verifier
Rscript -e 'testthat::test_dir("tests/testthat")'
bash paper/build.sh                # Research Brief and slides from results/
```

There is no repository-wide run script; each project runs from its own
folder. Pre-publication safety check of the whole repository (it also runs
the stricter check of project 42 on its folder):
`bash checks/check_public_safety.sh`.

Requirements and outputs are in the project README.

## Earlier home of project 42

Project 42 was first released as its own repository,
[paraguay-agri-index-insurance](https://github.com/Juan-Gonzalez-M/paraguay-agri-index-insurance),
where v1.0.0 remains. From v1.1.0 it lives in this repository as a
preliminary project.

## Citation and licence

The MIT licence ([LICENSE](LICENSE)) covers the code and the author's own
text. It does not relicense the sources: the input filters in each project's
`data/derived/` and the results derived from them remain subject to their publishers' terms
(see [DATA_SOURCES.md](DATA_SOURCES.md); the MAG data are public information
that article 38 and Annex II of Decree 4064/2015, which regulates Law
5282/2014, license for transformation and redistribution with attribution:
<https://informacionpublica.paraguay.gov.py/public/decreto_4064.pdf>,
<https://www.bacn.gov.py/leyes-paraguayas/3013/ley-n-5282-libre-acceso->; this repository is not endorsed by the MAG). Cite with [CITATION.cff](CITATION.cff).

*The views expressed are those of the author and do not necessarily reflect those of the Central Bank of Paraguay.*
