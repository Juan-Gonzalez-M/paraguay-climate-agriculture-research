# 10R v4 · Validación con ventana expansiva: resultados

Especificación previa: [ESPECIFICACION_10R_v4.md](ESPECIFICACION_10R_v4.md). Ejecución:
`ventana_expansiva_10r_v4_20261004T231801525409Z`
(1,0 s; pico RSS 166 MiB; base, insumos y código sin cambios). Reproduce la
validación dejando una campaña fuera de v3 sin modificar su script
(diferencias ≤ 4e-14 en el RMSE total de los cuatro modelos).

## Resultados (11 campañas objetivo, 2014/15–2024/25; 148 departamento-campañas)

| Modelo | RMSE total | Gana a `base` (campañas) | Prueba de signos p | Mejora | Robusta |
|---|---:|---:|---:|---|---|
| `base` (FE + tendencia) | 32,4 | — | — | — | — |
| **`v1` (SPEI dic–feb + calor)** | **28,6** | 7 de 11 | 0,55 | sí | no |
| `v3` (nov–ene) | 34,6 | 3 de 11 | 0,23 | no | no |
| `ndvi` (nov–ene) | 32,5 | 3 de 11 | 0,23 | no | no |

Por campaña (RMSE, `base` → `v1`): la mejora se concentra en la sequía de
**2021/22 (66,0 → 32,4)**, en 2018/19 (28,3 → 16,6) y en 2024/25 (47,3 → 34,6).
Las primeras dos campañas objetivo empeoran mucho (2014/15: 18,0 → 42,6;
2015/16: 13,0 → 36,3), cuando el modelo se entrena con sólo siete u ocho
campañas y el coeficiente de sequía depende de 2008/09 y 2011/12.

Error en la producción nacional (superficie observada × rendimiento predicho):
en 2021/22 `base` sobreestima la cosecha en 111% y `v1` en 22%; en 2014/15 y
2015/16 `v1` la sobreestima en 59% y 45%. Detalle en `validacion_expansiva.csv`.

> **Retirada (2026-11):** se retira «producción nacional». Para los departamentos evaluados, con la superficie observada, `base` sobrepredice la producción de 2021/22 en 110,7% y `v1` en 22,5%; los errores de `v1` son +58,9% en 2014/15 y +45,4% en 2015/16 (`results/v4/validacion_expansiva.csv`). La mediana del error absoluto de producción en las 11 campañas es 11,3% para `v1` y 7,7% para `base` (`results/sensibilidad/v4_resumen_objetivos.csv`).

> **Corrección (2026-11):** No es producción nacional: la comparación de 2021/22 cubre los 13 departamentos evaluados (el panel de esa campaña tiene 16) y `v1` la sobrepredice en 22,5% (`base`, en 111%); sin 2021/22 en la evaluación, el RMSE es 27,1 para `base` y 28,2 para `v1` (`results/v4/validacion_expansiva.csv`). La evaluación fuera de muestra (v3 y v4) predice cada campaña con el clima observado dentro de esa misma campaña y con índices estandarizados sobre períodos que incluyen años posteriores: es una evaluación retrospectiva, no un pronóstico en tiempo real ni una alerta temprana. Con efectos fijos de campaña el coeficiente de sequía (dic–feb) cae de 17,9 a 5,7 y su intervalo Driscoll–Kraay aproximado [−2,0; 13,4] incluye cero (R2 de RESULTADOS_10R.md). Sin esos efectos el coeficiente es una asociación, no un efecto causal: absorbe también otros shocks nacionales que coinciden con la sequía.

## Lectura según los criterios fijados

1. **`v1` mejora en tiempo pseudo-real** (RMSE −12%), pero **no es robusta**:
   gana en 7 de 11 campañas. Su valor está en las sequías grandes, que es donde
   un modelo sin clima falla por completo.

   > **Retirada (2026-11):** se retiran «tiempo pseudo-real» y «su valor está en las sequías grandes». Con el clima observado de la campaña objetivo, `v1` reduce el RMSE agregado en 11,8% y gana en 7 de 11 campañas; sin 2021/22 el orden se invierte (28,2 frente a 27,1 de `base`), y 2021/22 aporta el 124% de la reducción neta de errores al cuadrado (`results/sensibilidad/v4_contribucion_por_campania.csv`). Una de las siete victorias es marginal: 2017/18, 7,909 frente a 7,937.
2. **El NDVI y la ventana nov–ene no superan a `base`** cuando sólo se usan
   campañas anteriores. La conclusión de v3 de que el NDVI predice «casi tan
   bien como el mejor modelo» se apoyaba en entrenar con campañas posteriores;
   no se traslada al uso operativo con esta especificación.
3. **Consecuencia:** el índice de pérdida de 10R puede presentarse como
   **alerta de sequía severa** (acierta la magnitud de 2021/22 con información
   previa), no como proyección general del rendimiento en años normales, donde
   puede introducir errores grandes si el entrenamiento es corto.

   > **Retirada (2026-11):** el modelo dic–feb redujo el error de 2021/22 condicionado al clima observado durante la campaña; su desempeño como alerta temprana no se evaluó. 2021/22 coincide además con un quiebre de medición del MAG («Datos del Censo», departamentos que entran al panel; ver README del proyecto).

   > **Corrección (2026-11):** Se retira la lectura de «alerta de sequía severa». La evaluación fuera de muestra (v3 y v4) predice cada campaña con el clima observado dentro de esa misma campaña y con índices estandarizados sobre períodos que incluyen años posteriores: es una evaluación retrospectiva, no un pronóstico en tiempo real ni una alerta temprana. En v4, la comparación de producción de 2021/22 cubre los 13 departamentos evaluados (el panel de esa campaña tiene 16) y `v1` la sobrepredice en 22,5% (`base`, en 111%); sin 2021/22 en la evaluación, el RMSE es 27,1 para `base` y 28,2 para `v1` (`results/v4/validacion_expansiva.csv`). Con efectos fijos de campaña el coeficiente de sequía (dic–feb) cae de 17,9 a 5,7 y su intervalo Driscoll–Kraay aproximado [−2,0; 13,4] incluye cero (R2 de RESULTADOS_10R.md). Sin esos efectos el coeficiente es una asociación, no un efecto causal: absorbe también otros shocks nacionales que coinciden con la sequía.

## Límites

No es tiempo real: SPEI calibrado 1991–2020 y NDVI estandarizado 2000–2019;
rendimientos MAG en su revisión actual. 11 campañas objetivo es poco para
distinguir modelos con precisión.
