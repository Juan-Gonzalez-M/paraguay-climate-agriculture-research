# 10R v2 · Sequía con umbral en SPEI = −1: resultados

Especificación previa: [ESPECIFICACION_10R_v2.md](ESPECIFICACION_10R_v2.md). Ejecución:
`sequia_soja_10r_v2_20260928T174319546583Z`
(1,0 s; base sin cambios).

## Resultado

| Término | v2 | IC 95% | v1 (lineal) |
|---|---:|---|---:|
| Sequía entre 0 y −1 (`β_1`) | 12,2 | [−9,0; 33,5] | 17,9 [8,9; 26,8] |
| Pendiente extra bajo −1 (`β_2`) | 11,3 | [−21,0; 43,6] | — |

| Validación (RMSE, dejando una campaña fuera) | Sin clima | v1 | v2 |
|---|---:|---:|---:|
| Total | 34,1 | **28,6** | 29,5 |
| 2012/13 (moderada) | 18,6 | 34,7 | 34,1 |
| 2013/14 (moderada) | 16,2 | 27,0 | 26,3 |
| 2021/22 (extrema) | 67,6 | 40,9 | 45,8 |

## Lectura

1. **El umbral no se sostiene:** `β_2` es impreciso y la validación empeora
   levemente. Se mantiene **v1 (lineal) como especificación principal** del
   proyecto 10.
2. El error en los años moderados no desaparece con el umbral. El problema no
   parece ser la forma funcional sino **el momento de la medición**: un SPEI
   negativo en febrero puede llegar después del período crítico de parte de
   la zafra. La sensibilidad con SPEI-6 de marzo (R3) cambia de forma los
   coeficientes (−42,6 por debajo de −1), lo que confirma que el resultado es
   sensible a la ventana.
3. El índice de pérdida de v2 da intervalos que incluyen cero en los años
   moderados y conserva las pérdidas extremas: 2021/22, 80% [55; 110];
   2011/12, 40% [19; 59].

## Mejoras posibles con datos nuevos

- Fechas de siembra por departamento y año (MAG o encuestas de gremios) para
  alinear la ventana crítica de cada campaña, en lugar de fijarla en febrero.
- Clima diario (ERA5-Land diario o CHIRPS diario) para acumular déficit
  hídrico solo durante la floración y el llenado de grano.
- Rendimientos de zafra y zafriña por separado.
