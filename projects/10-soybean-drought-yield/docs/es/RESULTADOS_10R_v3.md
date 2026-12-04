# 10R v3 · Ventana crítica según el calendario del USDA: resultados

Especificación previa: [ESPECIFICACION_10R_v3.md](ESPECIFICACION_10R_v3.md). Ejecución:
`sequia_soja_10r_v3_20260929T140833160392Z`
(1,0 s; pico RSS 168 MiB; base sin cambios). Misma muestra que v1: 240
departamento-campañas, 2007/08–2024/25. Calendario: USDA FAS GAIN PA2026-0002,
p. 3 (zafra sembrada de fines de agosto a mediados de noviembre).

## Coeficientes (100 × log rendimiento)

| Especificación | Sequía | IC 95% | Calor (por día) |
|---|---:|---|---:|
| **v3: SPEI-3 de enero (nov–ene)** | **15,2** | [5,9; 24,5] | −0,77 |
| v1: SPEI-3 de febrero (dic–feb), misma muestra | 17,9 | [8,9; 26,8] | −0,42 |
| S1: humedad del suelo nov–ene (por desvío) | 6,5 | [−5,1; 18,1] | −1,05 |
| S2: v3 + sequía feb–abr (zafriña) | 16,9 (zafra); 6,8 (zafriña) | zafriña [−4,3; 17,9] | −0,66 |
| R4: v3 sin 2021/22 | 10,8 | [−5,5; 27,1] | −0,29 |
| NDVI nov–ene (referencia, por desvío) | 21,0 | [13,8; 28,3] | — |

## Validación dejando una campaña fuera (RMSE)

| Campaña | Sin clima | v1 | **v3** | S1 | S2 | NDVI |
|---|---:|---:|---:|---:|---:|---:|
| **Total** | 34,1 | **28,6** | 31,7 | 34,2 | 32,1 | 29,3 |
| 2008/09 (sequía) | 58,8 | 53,6 | 45,4 | 47,3 | 46,3 | **26,9** |
| 2011/12 (sequía) | 52,3 | **31,4** | 39,6 | 45,9 | 39,4 | 33,8 |
| 2012/13 (moderada) | 18,6 | 34,7 | 30,6 | 38,0 | 29,2 | **12,1** |
| 2013/14 (moderada) | 16,2 | 27,0 | 18,7 | 14,4 | 17,6 | **11,8** |
| 2021/22 (sequía extrema) | 67,6 | **40,9** | 48,5 | 58,6 | 50,9 | 47,9 |
| 2022/23 | 26,4 | 27,5 | 38,6 | 26,0 | 39,3 | 33,8 |
| 2023/24 | 30,5 | 31,5 | 43,1 | 50,0 | 41,4 | 38,6 |

**Decisión según la regla fijada:** v3 mejora los años moderados (2012/13 y
2013/14) pero empeora el total (31,7 frente a 28,6). **Se mantiene v1 como
principal.** El índice de pérdida vigente sigue siendo el de v1 (el archivo de
esta corrida lo recalcula con v1).

## Lectura

1. **El efecto de la sequía es robusto a la ventana:** 15–18 log-puntos por
   unidad de SPEI con nov–ene o dic–feb. La conclusión central de 10R no
   depende de la elección del mes.

   > **Corrección (2026-11):** Un tamaño parecido entre ventanas no es robustez: estimado sin 2021/22, el coeficiente nov–ene cae a 10,8 y su intervalo [−5,5; 27,1] incluye cero (`results/v3/coeficientes.csv`, R4). Con efectos fijos de campaña el coeficiente de sequía (dic–feb) cae de 17,9 a 5,7 y su intervalo Driscoll–Kraay aproximado [−2,0; 13,4] incluye cero (R2 de RESULTADOS_10R.md). Sin esos efectos el coeficiente es una asociación, no un efecto causal: absorbe también otros shocks nacionales que coinciden con la sequía. La evaluación fuera de muestra (v3 y v4) predice cada campaña con el clima observado dentro de esa misma campaña y con índices estandarizados sobre períodos que incluyen años posteriores: es una evaluación retrospectiva, no un pronóstico en tiempo real ni una alerta temprana. En v4, la comparación de producción de 2021/22 cubre los 13 departamentos evaluados (el panel de esa campaña tiene 16) y `v1` la sobrepredice en 22,5% (`base`, en 111%); sin 2021/22 en la evaluación, el RMSE es 27,1 para `base` y 28,2 para `v1` (`results/v4/validacion_expansiva.csv`).

2. **Ninguna ventana fija resuelve los años moderados y los extremos a la
   vez.** Nov–ene acierta más en las campañas en que la sequía fue temprana
   (2012/13, 2013/14) y dic–feb en las de sequía tardía (2021/22, 2022/23).
   El momento de la sequía cambia de un año a otro. Con una fecha de siembra
   parecida entre departamentos, la variación relevante es entre años, no
   entre departamentos.
3. **La humedad del suelo no mejora al SPEI** (S1 es el peor modelo): la
   reanálisis de humedad a 1 km agregada por departamento es ruidosa para
   este uso.
4. **La zafriña no agrega información** (6,8, impreciso), coherente con su
   peso de ~10%.
5. **El NDVI de nov–ene predice casi tan bien como el mejor modelo climático
   (29,3) y es el mejor en los años moderados.** No es un shock exógeno
   (mide el daño ya ocurrido), pero sirve como **indicador temprano de
   cosecha**: está disponible a comienzos de febrero, antes de la cosecha y
   meses antes de la estimación oficial. Puede servir para proyectar el PIB
   agrícola. (v4 corrige esta lectura: ver RESULTADOS_10R_v4.md.)

   > **Retirada (2026-11):** se retira la lectura de indicador temprano de cosecha y de uso para proyectar el PIB agrícola. El NDVI de nov–ene fue competitivo en la validación dejando una campaña fuera y no mejoró el RMSE agregado de `base` en la ventana expansiva (32,5 frente a 32,4; `results/v4/comparacion_base.csv`). Su rezago de publicación y su valor para proyectar el PIB no se evaluaron. El calendario citado en ESPECIFICACION_10R_v3.md ubica el inicio de la cosecha de la zafra a fines de diciembre, antes de comienzos de febrero.

   > **Corrección (2026-11):** La evaluación fuera de muestra (v3 y v4) predice cada campaña con el clima observado dentro de esa misma campaña y con índices estandarizados sobre períodos que incluyen años posteriores: es una evaluación retrospectiva, no un pronóstico en tiempo real ni una alerta temprana. En v4, con entrenamiento sólo en campañas anteriores, el NDVI no supera a `base` (RMSE 32,5 frente a 32,4; `results/v4/comparacion_base.csv`): no se sostiene su valor como indicador temprano de cosecha. Con efectos fijos de campaña el coeficiente de sequía (dic–feb) cae de 17,9 a 5,7 y su intervalo Driscoll–Kraay aproximado [−2,0; 13,4] incluye cero (R2 de RESULTADOS_10R.md). Sin esos efectos el coeficiente es una asociación, no un efecto causal: absorbe también otros shocks nacionales que coinciden con la sequía. En v4, la comparación de producción de 2021/22 cubre los 13 departamentos evaluados (el panel de esa campaña tiene 16) y `v1` la sobrepredice en 22,5% (`base`, en 111%); sin 2021/22 en la evaluación, el RMSE es 27,1 para `base` y 28,2 para `v1` (`results/v4/validacion_expansiva.csv`).

6. Sin 2021/22, v3 pierde precisión (10,8, IC incluye 0): la ventana nov–ene
   depende más del año extremo que v1.

## Mejoras posibles con datos nuevos

- **Clima diario por departamento** (CHIRPS diario o ERA5-Land diario, ambos
  públicos): déficit hídrico acumulado en los días posteriores a una fecha de
  siembra típica, con grados-día. Una ventana fenológica móvil por año podría
  captar tanto las sequías tempranas como las tardías.
- **Avance de siembra semanal por año** (CAPECO o informes de gremios): la
  fecha común cambia entre años (por ejemplo, siembras tardías por falta de
  lluvia en septiembre), aunque no entre departamentos.
- Combinar un modelo de dos ventanas (temprana y tardía) fijado de antemano.
  No se hizo aquí para no elegir después de ver la validación.
- **Nowcast con NDVI:** una especificación dedicada, con NDVI de enero y
  evaluación en tiempo real, para el pronóstico del PIB agrícola (proyectos
  14 y 15).
