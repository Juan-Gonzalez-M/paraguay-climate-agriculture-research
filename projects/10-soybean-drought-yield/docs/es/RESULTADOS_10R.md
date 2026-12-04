# 10R · Sequía y calor del período crítico y rendimiento de la soja: resultados

Especificación previa: [ESPECIFICACION_10R.md](ESPECIFICACION_10R.md). Ejecución vigente:
`sequia_soja_10r_20260928T165113565517Z`
(1,0 s; pico RSS 158 MiB; base sin cambios). La corrida
`sequia_soja_10r_20260928T165036436607Z` queda superada: tomó en silencio la
primera de dos copias. En la vigente, los 170 pares duplicados de los dos
libros MAG solapados (2020/21–2024/25) se colapsan de forma explícita, tras
verificar que sus valores son idénticos. Coeficientes y pérdidas son iguales
en ambas corridas.

## Muestra

240 observaciones departamento-campaña con superficie y rendimiento
positivos: 16 departamentos y 18 campañas (2007/08 a 2024/25). No hay casos
con superficie positiva y rendimiento cero.

## Resultado principal

| Término | Coeficiente (100 × log rend.) | IC 95% (Driscoll-Kraay) |
|---|---:|---|
| Sequía `min(SPEI-3 feb, 0)` | **17,9** por unidad de SPEI | [8,9; 26,8] |
| Exceso de humedad `max(SPEI-3, 0)` | −1,4 | [−10,9; 8,0] |
| Días con máxima ≥ 35 °C (dic–feb) | −0,42 por día | [−1,15; 0,31] |

Un SPEI-3 de febrero de −1 (sequía moderada) se asocia con alrededor de 16% menos
rendimiento; uno de −2,5, como en 2021/22, con alrededor de 36% menos, antes de
sumar el calor.

- **R1** (ponderado por superficie previa): sequía 18,5 [8,1; 28,8]; el calor
  pasa a ser significativo, −0,84 [−1,52; −0,17].
- **R2** (efectos fijos de campaña): sequía 5,7 [−2,0; 13,4]. La identificación
  viene sobre todo de la variación común entre años, como se anticipaba: la
  diferencia entre departamentos dentro de un mismo año es menor y ruidosa.
- **R3** (SPEI-6 de marzo): sequía 8,7, impreciso; el calor −1,22 [−1,86; −0,59].
- **R4** (sin 2021/22): sequía 16,0 [4,5; 27,4]. **No depende del peor año.**

  > **Retirada (2026-11):** se retira «No depende del peor año». Sin los tres episodios de sequía del registro (2008/09, 2011/12 y 2021/22) el coeficiente agrupado dic–feb cae a 7,44 [1,65; 13,22], y con efectos fijos de campaña es 5,7 [−2,0; 13,4] (`results/sensibilidad/eliminacion_campania.csv`, `results/sensibilidad/efectos_fijos_campania.csv`). R1, R2 y R4 se reconstruyen con el panel publicado en `results/sensibilidad/robustez_v1.csv`; R3 necesita una serie no distribuida.

## Validación dejando una campaña fuera

RMSE de 100 × log(rend.): 34,1 sin clima frente a **28,6 con clima** (−16%).
La mejora se concentra en las sequías extremas: 2021/22 pasa de 67,6 a 40,9,
2011/12 de 52,3 a 31,4 y 2008/09 de 58,8 a 53,6. En años de sequía moderada el
modelo con clima **empeora**: 2012/13 pasa de 18,6 a 34,7 y 2013/14 de 16,2 a
27,0.

## Pérdida implícita por campaña

`perdida_implicita_por_campania.csv` y `perdida_por_campania.png`. Pérdida
frente a un clima neutro, en % de la producción observada: 2021/22, 78%
[45; 111]; 2011/12, 41% [20; 62]; 2008/09, 18% [7; 30].

**Advertencia:** las pérdidas de 15–25% en 2012/13, 2013/14 y 2022/23–2024/25
provienen de SPEI moderadamente negativos. La validación muestra que el modelo
lineal sobreestima en esos años (2013/14 fue una cosecha alta). No usar el
índice en años moderados sin la extensión de abajo.

## Lectura y siguiente versión

1. La sequía del período crítico tiene un efecto grande, preciso y robusto
   sobre el rendimiento de la soja. La nulidad de la grilla anterior
   (0 de 63 coeficientes tras Holm) era un problema de potencia y de
   especificación, no de ausencia de efecto.

   > **Retirada (2026-11):** se retira «efecto grande, preciso y robusto». La especificación agrupada estima una asociación de tamaño apreciable que se atenúa con efectos fijos de campaña (5,7 [−2,0; 13,4]). La grilla anterior no tuvo rechazos tras Holm; estos ejercicios no permiten distinguir entre baja potencia, sensibilidad a la especificación y efectos pequeños.
2. La evidencia de la validación apunta a una no linealidad: pocas pérdidas con
   SPEI entre 0 y −1 y pérdidas grandes por debajo. **10R v2** debería fijar de
   antemano un umbral (por ejemplo, un tramo por debajo de −1) y repetir la
   validación. No se hizo aquí para no elegir la forma después de ver los datos.
3. El índice de pérdida de los años extremos ya puede servir como shock
   agrícola exógeno para 09, 12 y 13 [nota editorial 2026-11: 09, 12 y 13 son otros proyectos del programa de investigación del autor (ENSO no lineal, inflación climática y clima y riesgo de crédito), no incluidos en esta publicación].

   > **Retirada (2026-11):** se retira el uso como shock exógeno. La serie es un ajuste del modelo dentro de la muestra, construido con la producción observada y coeficientes climáticos estimados; su exogeneidad para otros análisis no está establecida.

> **Corrección (2026-11):** Con efectos fijos de campaña el coeficiente de sequía (dic–feb) cae de 17,9 a 5,7 y su intervalo Driscoll–Kraay aproximado [−2,0; 13,4] incluye cero (R2 de RESULTADOS_10R.md). Sin esos efectos el coeficiente es una asociación, no un efecto causal: absorbe también otros shocks nacionales que coinciden con la sequía. La evaluación fuera de muestra (v3 y v4) predice cada campaña con el clima observado dentro de esa misma campaña y con índices estandarizados sobre períodos que incluyen años posteriores: es una evaluación retrospectiva, no un pronóstico en tiempo real ni una alerta temprana. En v4, la comparación de producción de 2021/22 cubre los 13 departamentos evaluados (el panel de esa campaña tiene 16) y `v1` la sobrepredice en 22,5% (`base`, en 111%); sin 2021/22 en la evaluación, el RMSE es 27,1 para `base` y 28,2 para `v1` (`results/v4/validacion_expansiva.csv`). El índice de pérdida es un ajuste contrafactual dentro de la muestra, no un shock exógeno validado (ver README.md de esta carpeta).
