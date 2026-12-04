# 10R · Sequía y calor en el período crítico y rendimiento de la soja — especificación previa

Redactada el 2026-09-28 **antes de estimar**. Reemplaza, como pregunta
principal del proyecto 10, la grilla de ventanas de la corrida anterior, que
se conserva como exploración. Una sola ecuación principal, con sensibilidades
fijadas.

## Pregunta

¿Cuánto rendimiento de soja pierde un departamento por sequía y por calor
extremo en el período crítico (floración y llenado de grano, diciembre a
febrero), y cuánta producción nacional implica eso en cada campaña?

## Datos

- Rendimiento y superficie de soja por departamento, MAG
  (`data/clima/agro_mag_departamental.csv`), campañas 2007/08 a 2024/25. La
  fecha 1 de julio del CSV identifica la campaña (julio a junio), no la cosecha.
- Muestra: departamento-campaña con superficie > 0 y rendimiento > 0. Los casos
  con superficie > 0 y rendimiento = 0 se cuentan aparte y no se imputan.
- `D_{d,c}`: `min(SPEI-3, 0)` de febrero del año de cosecha (cubre diciembre a
  febrero), departamento `d` (`data/clima/clima_spei.csv`).
- `W_{d,c}`: `max(SPEI-3, 0)` del mismo mes (exceso de humedad).
- `K_{d,c}`: suma de días con máxima ≥ 35 °C en diciembre, enero y febrero
  (ERA5-Land, `data/clima/clima_era5land.csv`).

**Limitación declarada:** el dato de soja del MAG no separa zafra y zafriña por
año. El período crítico corresponde a la zafra, que domina la producción.

## Modelo principal

`100 × log(rend_{d,c}) = α_d + τ_d · c + β_D D_{d,c} + β_W W_{d,c} + β_K K_{d,c} + ε_{d,c}`

- Efecto fijo y tendencia lineal por departamento, sin efectos fijos de año:
  la sequía es en gran parte común al país y un efecto de año la absorbería.
- Errores Driscoll-Kraay por campaña (1 rezago), sin ponderar.
- Hipótesis: `β_D > 0` (SPEI más negativo, menor rendimiento) y `β_K < 0`.

## Validación fijada

Predicción dejando una campaña fuera: se estima sin la campaña `c` y se
predice `c`. Se compara el RMSE con el modelo sin clima (solo efecto fijo y
tendencia). Se informa también por campaña.

## Sensibilidades fijadas

- **R1:** ponderado por la superficie de la campaña anterior del departamento.
- **R2:** con efectos fijos de campaña (identifica solo con la variación entre
  departamentos dentro de cada año).
- **R3:** SPEI-6 de marzo en lugar de SPEI-3 de febrero.
- **R4:** sin la campaña 2021/22.

## Producto derivado

Pérdida implícita por campaña: `Σ_d sup_{d,c} × rend_{d,c} × (1 − exp(−β̂·x_{d,c}/100))`,
es decir, las toneladas que el clima observado restó frente a un clima neutro
(D = W = 0, K en su media departamental). Se conserva como índice de shock
climático agrícola para 09, 12 y 13 [nota editorial 2026-11: 09, 12 y 13 son otros proyectos del programa de investigación del autor (ENSO no lineal, inflación climática y clima y riesgo de crédito), no incluidos en esta publicación], con su incertidumbre (IC por el método
delta sobre `β`).
