# Spanish research record (historical)

These documents are the project's original research record, kept as written:
the specification of each step (v1–v4), written before its run, and the
results of each step. They describe the original research environment.
Commands, folder names (`data/clima/…`), run identifiers and references to
other projects of the author's research tree belong to that environment and
are kept as provenance.

**Editorial notes for this release (2026-11-28).** The record is not
rewritten; these notes correct how parts of it should be read. In 2026-11 the
private output folder was removed from the run identifiers, a bracketed note
explains the project numbers 09, 12 and 13, and notes headed "Corrección
(2026-11):" were added next to the passages of `RESULTADOS_10R.md`,
`RESULTADOS_10R_v3.md` and `RESULTADOS_10R_v4.md` that overstate the results
(see `CHANGELOG.md` at the repository root).

- `RESULTADOS_10R_v4.md`, "Lectura", point 3, says that the loss index can be
  presented as a severe-drought alert that gets 2021/22 right "con
  información previa". That claim is withdrawn. The v4 test estimates the
  coefficients on earlier seasons but predicts each target season with its
  own in-season climate, and SPEI, soil moisture and NDVI are standardised on
  reference periods that include later years. v4 is a retrospective
  evaluation conditional on observed climate, not a pre-season forecast or
  an early warning. Leaving 2021/22 out of the evaluation, v1 does not beat
  the baseline (project README).
- `ESPECIFICACION_10R.md`, "Producto derivado", writes the implied-loss factor
  as `1 − exp(−β̂·x/100)`. The code computes `exp(−effect/100) − 1`, the
  opposite sign, so that positive values are tonnes attributed to observed
  climate. The executed formula is the one in the code; the result is an
  in-sample counterfactual adjustment, not a validated loss estimate.
- `RESULTADOS_10R.md`, R4, "No depende del peor año", refers to the
  December–February window. For November–January, estimated without
  2021/22, the drought interval includes zero (`results/v3/coeficientes.csv`).
- References to "tiempo pseudo-real" and "uso operativo" in the v4 record
  should be read in the same retrospective sense.

**Notas de retiro (2026-11-29).** Junto a cada pasaje exagerado del registro
(`RESULTADOS_10R.md`, R4 y puntos 1 y 3 de «Lectura»; `RESULTADOS_10R_v3.md`,
punto 5; `RESULTADOS_10R_v4.md`, error de producción y puntos 1 y 3 de
«Lectura») hay una nota «Retirada (2026-11):» que retira la afirmación y da
una redacción defendible, con cifras de `results/`. El texto original se
conserva. Las sensibilidades que las respaldan (efectos fijos de campaña,
eliminación por campaña, R1/R2/R4 de v1, intervalos con t17 y los dos
objetivos de v4) están en `results/sensibilidad/` y las produce
`src/sensibilidad_campania.R`, escrito para esta publicación.

To reproduce this release, follow the project README (`../../README.md`) and
its `run_all.sh`. Where the record and the release differ, the differences
are listed in `CHANGELOG.md` at the repository root.
