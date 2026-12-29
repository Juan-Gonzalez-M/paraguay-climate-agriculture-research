# 43 — Drought or Low River? Soybean Harvests and the Paraguay River since 1981

> **Preliminary research in progress.** Descriptive; results may change.
>
> The views expressed are those of the author and do not necessarily reflect those of the Central Bank of Paraguay.

## Main result

Under the main definitions, both severe droughts since 1981 (2012 and 2022) came with a low Paraguay River at Asunción, while the river ran low seven times without a drought. With only two drought episodes the brief is descriptive and claims no causal effect. In both drought years the harvest fell by about half, and grain exports over twelve months, relative to that year's production, do not point to a large postponement; in low-river-only years that ratio was about the same as in normal years (slightly lower over three months). That last reading holds when the low-river years are classified with the Pilar gauge, but only three harvests remain (2020, 2021 and 2024) and two of them fall inside the mixed episode of the 2022 drought. The coincidence of 2012 with a low river is not robust: under three alternative definitions (5th percentile, a 60-day March–August rule, the Pilar gauge) 2012 is a drought without a low river; 2022 stays mixed in all.

## Question

Did the soybean crop disappear in drought years, or was it only held back by a low river?

## Data

`data/derived/`: outputs of the exploration (episodes, definitions sensitivity, drought index by campaign, soybean production and exports relative to production, gauge residuals). The daily and monthly river levels are not redistributed, because their terms of use could not be verified; neither are the source files.

## Method

Drought: February SPEI-3 over the four main soybean departments with fixed area weights, at or below −1.5. Low river: 30 consecutive days below the seasonal 10th percentile (1991–2020) between February and August. Spells less than 60 days apart merge; a drought and a spell 365 days apart or less form one mixed episode. Definitions were fixed before the river data were examined. See `docs/es/DEFINICIONES.md`.

## Results

See the Research Brief (`paper/note.pdf`) and slides (`slides/slides.pdf`).

## Limits

Two drought episodes; crushing, stocks and meal and oil exports are not observed; the Asunción gauge reads lower relative to Pilar every year since 2020, and also in 2009–2017, and a datum change is not ruled out (confirmation pending); the national production series is replaced by the international one for two normal harvests (2004 and 2007).

## Reproduce

`sh run_all.sh` (pandas, matplotlib, latexmk, Beamer). It rebuilds `paper/numbers.tex`, the tables, figures, note and slides from `data/derived/`. The timeline figure and the lowest river level quoted in the brief need the monthly levels, so without them the published figure and value are kept. The R scripts in `src/` (Spanish comments) produced the derived files from inputs that are not included here, so they are provenance, not runnable from this folder. They write to a `salidas/` folder, whose files were copied to `data/derived/`; the monthly river file that the timeline figure needs is not produced here. Without the ENSO file `sequia.R` leaves `enso` empty and `bloques.R` omits it.

## Files

- `paper/`: Research Brief, generators and style. `slides/`: slides.
- `data/derived/`: inputs of the brief. `src/`: R scripts of the exploration. `docs/es/`: definitions (Spanish).
