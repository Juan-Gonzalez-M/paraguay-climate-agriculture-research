# 10R v4 · Validación con ventana expansiva (sólo campañas anteriores): especificación previa

Redactada el 2026-10-04 **antes de calcular**. La validación de 10R/10R v3 deja
una campaña fuera pero entrena con campañas **posteriores**, lo que no es posible
al usar el índice durante la cosecha. v4 repite la comparación entrenando sólo
con campañas anteriores, que es la prueba relevante para el uso operativo
(proyección del PIB agrícola antes de la cifra oficial).

## Reproducción

Se ejecuta sin modificar `sequia_soja_v3.R` con sus insumos archivados
(comprobados por SHA) en un entorno propio y se exige reproducir con tolerancia
1e-8 la validación dejando una campaña fuera de v3 (`validacion_dejar_campania_fuera.csv`,
fila total, para base, v1, v3 y NDVI).

## Diseño

- Misma muestra departamento–campaña de v3 (2007/08–2024/25).
- Para cada campaña objetivo `c` desde **2014/15** (primeras siete campañas sólo
  para entrenar), se estima con las campañas `< c` y se predice `c` para los
  departamentos con al menos tres campañas de entrenamiento (necesario para la
  tendencia departamental). 11 campañas objetivo.
- Modelos (los de v3, sin cambios): `base` (efecto fijo y tendencia por
  departamento), `v1` (Dv1, Wv1, K1: dic–feb), `v3` (D, W, K: nov–ene), `ndvi` (Dn, Wn).
- Métricas: RMSE de 100 × log rendimiento, total y por campaña; error en la
  producción nacional (toneladas, superficie observada × rendimiento predicho)
  por campaña.
- Comparación con `base`: número de campañas en que cada modelo tiene menor
  RMSE y prueba de signos bilateral sobre esas 11 campañas.

## Criterios de lectura fijados

- Un modelo «mejora en tiempo pseudo-real» si su RMSE total es menor que el de
  `base`. Se describe como «robusto» sólo si además gana en al menos 9 de 11
  campañas (prueba de signos, p ≈ 0,065).
- Si `v1` deja de superar a `base` en ventana expansiva, el índice de pérdida
  de 10R no se presenta como herramienta de proyección, sólo como medición ex post.

## Límites declarados

No es tiempo real: SPEI está calibrado con 1991–2020 y el NDVI se estandariza
con 2000–2019; ambos usan información posterior a algunas campañas objetivo.
Los rendimientos MAG son los de la revisión actual. La prueba mide sólo si la
relación estimada con el pasado sirve para campañas futuras.
