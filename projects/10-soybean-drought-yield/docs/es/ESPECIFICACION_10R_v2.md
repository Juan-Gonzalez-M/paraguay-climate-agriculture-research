# 10R v2 · Sequía con umbral — especificación previa

Redactada el 2026-09-28 después de 10R v1 y **antes de estimar esta versión**.
Motivo, declarado: la validación de v1 mostró que el efecto lineal predice bien
las sequías extremas y sobreestima las moderadas. El umbral se fija en −1 de
SPEI (sequía "moderada" en la clasificación usual del índice), no se busca
entre valores.

## Cambio respecto de v1

`100 × log(rend) = α_d + τ_d · c + β_1 min(SPEI-3, 0) + β_2 min(SPEI-3 + 1, 0) + β_W max(SPEI-3, 0) + β_K K + ε`

`β_1` es la pendiente entre 0 y −1; `β_1 + β_2`, la pendiente por debajo de −1.
Hipótesis: `β_2 > 0` (la pérdida se acelera por debajo del umbral).

Todo lo demás igual que v1: muestra, errores, validación dejando una campaña
fuera (comparada con v1 y con el modelo sin clima), índice de pérdida con IC
por método delta y sensibilidades R1 a R4.

## Mejoras posibles con datos nuevos (documentadas, no implementadas)

- Separar zafra y zafriña por año (MAG por campaña y tipo de siembra).
- Grados-día de calor extremo diarios (ERA5-Land diario) en lugar de días
  mensuales con máxima ≥ 35 °C.
- Superficie de soja por departamento y año para ponderar el clima dentro del
  departamento (máscaras de cultivo satelitales, por ejemplo MapBiomas Paraguay).
