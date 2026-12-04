# 10R v3 · Ventana crítica según el calendario del USDA — especificación previa

Redactada el 2026-09-29 **antes de estimar**. Motivo: v1 y v2 sobreestiman las
pérdidas en años de sequía moderada, y v2 sugirió que el problema es la
ventana temporal (SPEI de febrero) y no la forma funcional.

## Calendario (fuente fijada)

`data/clima/calendario_cultivos.csv`, con citas verificadas del USDA FAS GAIN
(Oilseeds and Products Annual, Paraguay, PA2026-0002, p. 3):
- zafra sembrada de fines de agosto a mediados de noviembre y cosechada de
  fines de diciembre a mediados de marzo;
- zafriña sembrada de fines de enero a mediados de febrero y cosechada de
  mediados de mayo a julio (≈10% de la producción).

La fecha de siembra es similar entre departamentos (práctica confirmada por el
autor; no documentada en una fuente publicada), por lo que se usa una ventana común. Con un ciclo de 110–130 días,
floración y llenado de grano (R1–R6, ≈ 45–110 días desde la siembra) de la
mayor parte de la zafra caen en **noviembre–enero**.

## Modelo principal

Igual a 10R v1 (efecto fijo y tendencia por departamento, Driscoll-Kraay por
campaña, 1 rezago), cambiando solo la ventana:
- `D = min(SPEI-3 de enero, 0)`, `W = max(SPEI-3 de enero, 0)` (nov–ene);
- `K` = días con máxima ≥ 35 °C en noviembre, diciembre y enero (ERA5-Land).

## Sensibilidades fijadas

- **S1, humedad del suelo:** promedio nov–ene de la humedad volumétrica en
  7–28 y 28–100 cm (ERA5-Land, media simple de las dos capas), estandarizado
  por departamento con la media y el desvío de 1991–2020 de la misma ventana;
  `D_s = min(z, 0)`, `W_s = max(z, 0)`, más `K`.
- **S2, zafriña:** principal más `min(SPEI-3 de abril, 0)` (feb–abr).
- **S3, ventana de v1** (SPEI-3 de febrero, calor dic–feb) en la misma muestra,
  para comparar.
- **R4:** principal sin 2021/22.

## Validación (dejar una campaña fuera)

RMSE de 100 × log(rendimiento) para: sin clima, v1 (S3), principal v3, S1, S2
y un modelo **NDVI**: anomalía de NDVI nov–ene (MODIS, promedio de los tres
meses, estandarizada por departamento con 2001–2020) en tramos negativo y
positivo, sin variables climáticas. El NDVI es un indicador de resultado
(la vegetación ya refleja el daño), no un shock; se usa solo como referencia
de pronóstico temprano.

**Regla de decisión fijada:** v3 reemplaza a v1 como especificación principal
del proyecto 10 si su RMSE total es menor y si reduce el error en al menos una
de las dos campañas moderadas señaladas en v1 (2012/13 y 2013/14). Si no, v1
se mantiene y v3 se informa como sensibilidad.

## Producto

Pérdida implícita por campaña con el modelo que resulte principal, con IC por
método delta.
