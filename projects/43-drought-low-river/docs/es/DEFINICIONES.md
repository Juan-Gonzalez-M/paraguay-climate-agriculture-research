# DEFINICIONES — prueba sequía frente a bajante (escritas antes de abrir cualquier serie de nivel del río)

> Registro fechado. En la versión pública se quitaron referencias a archivos y pasos de trabajo; las reglas, las fechas y el orden de los agregados son los originales.

Escrito: 2026-12-16 17:27 -03. Hasta esa fecha no se abrió ninguna serie de nivel del río. Sí se abrieron el SPEI-3 departamental y el área de soja, que son de solo lectura, para confirmar la cobertura y los códigos. Esas dos series definen la sequía, no la bajante.
Regla: después del conteo no se cambia nada de este archivo. Si hace falta algo nuevo, se agrega como sensibilidad, con fecha, en la sección «Agregados posteriores», y se dice que vino después.

## 1. Campaña
Campaña t: de septiembre de t−1 a agosto de t. Por ejemplo, la 2011/12 es la campaña 2012.

## 2. Sequía (se define por el clima, no por el rendimiento)
- **Principal:** el SPEI-3 de febrero de la campaña t, promediado entre Alto Paraná (PY-10), Itapúa (PY-07), Canindeyú (PY-14) y Caaguazú (PY-05), es ≤ −1,5.
  - Pesos fijos: el área sembrada de soja de cada departamento, promediada sobre las cinco primeras campañas disponibles (2007/08 a 2011/12). Fuente: MAG-DCEA, Síntesis Estadística.
  - **Advertencia:** la serie de área arranca en 2007/08, después del inicio de la muestra climática. Los pesos de 1981–2007 son anacrónicos.
  - SPEI-3: `projects/10-soybean-drought-yield/data/derived/spei3_department.csv`. Es cálculo propio con CHIRPS v3.0 menos la evapotranspiración de Hargreaves (ERA5-Land), con distribución log-logística y referencia 1991–2020. Cubre de 1981-03 a 2026-08 en los 17 departamentos.
  - Área: `.../data/derived/mag_soy_department.csv`, con la variable `soja_superficie`. Esos archivos se leen y no se tocan.
- **Sensibilidades:** umbrales de −1,0, −1,25 y −1,75, y el promedio de enero y febrero con el umbral de −1,5.
- La primera campaña con SPEI-3 de febrero es la 1981/82. El SPEI-3 de febrero de 1981 no existe, porque la serie arranca en 1981-03.

## 3. Bajante (las estaciones y la serie se eligen aparte, sin tocar estas reglas)
- **Principal:** el nivel diario de Asunción queda bajo el percentil 10 estacional durante 30 días consecutivos o más, entre febrero y agosto de la campaña t.
  - El percentil 10 estacional se calcula para cada día del año con los niveles de 1991–2020, en una ventana de calendario de ±15 días.
- **Sensibilidades:**
  - (a) 60 días o más bajo el percentil 10, no necesariamente consecutivos, entre marzo y agosto.
  - (b) Percentil 5.
  - (c) Percentil 15.
  - (d) Pilar en lugar de Asunción, con la misma regla.
  - (e) Año calendario: 30 días consecutivos en cualquier mes del año calendario t, asignados a la campaña que contiene esos días.
  - (f) Si se encuentra un umbral de calado operativo publicado para Asunción o Pilar, nivel bajo ese umbral durante 30 días consecutivos entre febrero y agosto.
  - (g) Ventana de enero a agosto: se agrega por el calendario (ver §6).
- **Se registra aparte y no entra al conteo:**
  - Bajantes de septiembre a enero, con la misma regla que la principal pero en esos meses. Miden la exposición de las importaciones.
  - Un indicador del Paraná: afluencia o generación de Itaipú, si hay serie mensual publicada.

## 4. Bloques
- Los tramos de bajante separados por menos de 60 días se unen en un solo tramo.
- Una bajante de varios años cuenta como un solo bloque.
- Las campañas secas consecutivas se unen en un solo bloque.
- Si una sequía y una bajante caen a menos de doce meses una de otra, el bloque es mixto, también cuando la bajante llega después de la sequía.
  - Para medir los doce meses, la sequía de la campaña t se fecha en febrero de t, y la bajante en su primer y último día.
- Tipos de bloque: solo sequía, solo bajante y mixto.
- La unidad de conteo es el bloque, no el mes.
- «Fuera de 2019–2022» quiere decir que ningún día del bloque cae entre el 1/1/2019 y el 31/12/2022.

## 5. Años de precios extremos y quiebres tributarios (lista cerrada antes del conteo)

**Precios.** Se usa el precio internacional anual de la soja del FMI (Primary Commodity Prices, serie FRED PSOYBUSDA, en US$ nominales por tonelada, de 1992 a 2025). Consultado el 16/12/2026 en https://fred.stlouisfed.org/data/PSOYBUSDA.
- Regla: un año es extremo si su precio cambió 20 % o más en valor absoluto frente al año anterior (|Δlog| ≥ 0,20).
- Años extremos:

  | Año | Δlog |
  |---|---|
  | 1996 | +0,21 |
  | 1998 | −0,23 |
  | 1999 | −0,24 |
  | 2003 | +0,21 |
  | 2005 | −0,22 |
  | 2007 | +0,38 |
  | 2008 | +0,36 |
  | 2011 | +0,23 |
  | 2015 | −0,28 |
  | 2021 | +0,37 |
  | 2024 | −0,25 |

- Niveles máximos de la serie: 2012 (538 US$/t) y 2022 (570 US$/t). Se registran como años de nivel extremo aunque no superen el umbral de cambio.
- Antes de 1992 no hay dato en esta fuente.

**Quiebres tributarios** (lista para la fase de estimación posterior; no entran a este conteo):
- **Ley 5061/2013.** Crea el IRAGRO y extiende el IVA a los productos agropecuarios. Vigente desde el 1/1/2014 (Decreto 1030/13). Fuente: DNIT, https://www.dnit.gov.py/web/portal-institucional/w/g-ley-n-5-061-13.
- **Ley 6380/2019.** Reemplaza el IRAGRO y el IRACIS por el IRE al 10 % y quita la devolución del crédito de IVA a los exportadores de productos agrícolas en estado natural. Vigente desde el 1/1/2020. Fuentes: DNIT, https://www.dnit.gov.py/web/portal-institucional/w/d-ley-n-6380-19, y EY Tax News del 14/10/2019.
- **Ley 2421/2004** (reordenamiento administrativo y adecuación fiscal): **sin verificar**. No apareció en la búsqueda; se mantiene en la lista como pendiente de fuente.
- **Proyecto de 2026** sobre la no devolución del IVA a los agroexportadores: según prensa (Última Hora, julio de 2026) lo aprobó el Senado. **Sin verificar** que esté vigente.

## 6. Calendario de la soja y ventana de febrero a agosto
Fuente: farmdoc daily, «Paraguay's Role in the Global Soybean Market», 21/4/2026, que cita a USDA-FAS (https://farmdocdaily.illinois.edu/2026/04/paraguays-role-in-the-global-soybean-market.html).
- La zafra se siembra entre fines de agosto y principios de noviembre, y se cosecha «from as early as late December into March».
- La zafriña se siembra entre fines de enero y principios de febrero, y se cosecha «from May through July».
- Prensa con datos de CAPECO: los embarques son fuertes ya en enero y febrero. En 2024, febrero superó el millón de toneladas y marzo cayó a 865 mil por la bajante (ABC Color, 13/4/2024).
- El calendario oficial de la USDA (ipad.fas.usda.gov) no se pudo consultar.

**Decisión.** La ventana principal de febrero a agosto **se mantiene**: cubre el pico de cosecha y embarque de la zafra (de febrero a junio) y la salida de la zafriña (hasta julio y agosto). Como la fuente muestra cosecha desde fines de diciembre y embarques importantes en enero, **se agrega la sensibilidad (g), de enero a agosto**.
- Las bajantes solo de enero siguen registradas en el bloque de septiembre a enero de la §3.

## 7. Clima de control (para la variación residual del nivel)
- Local: el SPEI-3 mensual del promedio ponderado de §2 y el de Presidente Hayes y Alto Paraguay (PY-15 y PY-16).
- Regional: el SPEI-3 del promedio nacional (PY-00).
- Rezagos de 0 a 12 meses.
- Si se consigue lluvia del Pantanal o nivel de Ladário, entran como control regional adicional y se dice que se agregaron.

## Agregados posteriores

- **2026-12-16 17:38 -03, antes de abrir cualquier serie diaria completa del río: cómo se implementa la §3 y la §4.** No cambia ninguna regla. Fija lo que el texto dejaba abierto:
  - *Tramo de bajante:* una racha máxima de días con el nivel bajo el umbral, en cualquier mes. Los tramos separados por menos de 60 días se unen. Un tramo unido **califica** como bajante (principal) si contiene una racha de 30 días consecutivos o más bajo el umbral dentro de febrero a agosto de algún año. Así, una bajante que sigue de un año al siguiente es un solo bloque (§4).
  - *Fechas de la bajante* (para la regla de los doce meses): el primer y el último día del tramo unido. **Sensibilidad (h):** en cambio, el primer y el último día de las rachas que califican, recortadas a la ventana.
  - *Las otras reglas:* (a) califica si un año suma 60 días o más bajo el percentil 10 entre marzo y agosto. (e) califica si tiene cualquier racha de 30 días o más. (g) califica si hay 30 días consecutivos entre enero y agosto.
  - *Registro aparte de septiembre a enero:* rachas de 30 días o más dentro de septiembre a enero que no califican por la regla principal.
  - *Percentil estacional:* el 29 de febrero se trata como el 28. La ventana de ±15 días es circular, cruza el fin de año. Se usa el cuantil tipo 7 de R.
  - *Datos:* las fechas duplicadas se promedian. Los huecos de hasta 5 días se interpolan linealmente. Los huecos más largos quedan como faltantes y cortan las rachas.
  - *Mixto:* una sequía (fechada el 1 de febrero de t; las campañas consecutivas se unen) y una bajante están a doce meses o menos si la distancia entre los dos intervalos es de 365 días o menos. Los bloques se arman como componentes conexos: una bajante puede unir dos sequías.
  - *Intensidad:* la sequía se mide por el SPEI-3 mínimo del bloque. La bajante, por el nivel mínimo, el déficit acumulado bajo el umbral (en metros por día) y los días bajo el umbral.
  - *ENSO:* el ONI de NOAA CPC (oni.ascii.txt, leído el 16/12/2026). La fase del bloque sale del ONI medio de sus meses, con sequías tomadas en DJF: Niño si es ≥ 0,5, Niña si es ≤ −0,5 y neutro en el resto.

- **2026-12-16 17:48 -03, antes de ver cualquier conteo con el río (la serie diaria todavía no llegó): cómo se implementa el conteo.** No cambia ninguna regla de §2–§4. Del lado de la sequía, el conteo ya se conocía desde el agregado anterior.
  - *Muestras:* un bloque pertenece a una muestra si empieza (`ini`) en la fecha de inicio de la muestra o después. Las fechas de inicio son estas:
    - física: 1981-03, el primer mes con SPEI;
    - PIB: 1994-01-01;
    - comercio: 2006-01-01, como estaba fijado (se agrega comercio desde 1994-01-01 como fila aparte, porque las toneladas por producto arrancan ahí);
    - fiscal: 2003-01-01.
    - Todas terminan en el último dato.
    - Cada muestra se cuenta también sin los bloques que tocan 2019–2022 (§4).
  - *Sensibilidades centrales* (para «los mismos bloques en las sensibilidades centrales»): en la sequía, u125, u175 y ene_feb; en la bajante, p05, p15, a60 y pilar. No son centrales u100, anual, ene_ago ni recortada: cambian la definición, no la calibran.
    - Un bloque «solo» de la combinación principal es **estable** si en cada combinación central (principal del otro lado) hay un bloque del mismo tipo cuyas fechas se superponen con las suyas.
  - *Retirar de a uno:* se saca cada pieza de la combinación principal, una por vez (una sequía o una bajante unida, fuera de 2019–2022), se vuelven a armar los bloques y se cuentan los «solo» de cada tipo fuera de 2019–2022. Se informa el mínimo. Así se capta que, al sacar una pieza, un bloque mixto puede pasar a «solo».
  - *Niveles:* se calculan con la regla fijada para cada combinación. Para el Nivel 2, los dos «solo sequía» se cuentan desde 2006, fuera de 2019–2022, igual que las bajantes; también se informa el conteo en la muestra física. El Nivel 3 cuenta fuera de 2019–2022. El nivel es «estable» solo si es el mismo en la principal y en todas las combinaciones centrales.
  - *Variación residual del nivel (§7):*
    - Variable: el promedio mensual del nivel de Asunción, como anomalía estandarizada por mes calendario con la referencia 1991–2020.
    - Regresores: el SPEI-3 local ponderado de §2, el promedio simple de PY-15 y PY-16 y el nacional PY-00, cada uno con rezagos de 0 a 12 meses. Es MCO, desde 1982 y fuera de 2019–2022.
    - Se informan el R², el desvío del residuo y la parte de la suma de cuadrados del residuo que cae en los meses de cada bloque con bajante. No entra ninguna variable económica.

- **2026-12-21 13:21 -03, antes de clasificar el río real (de la serie DMH solo se miró la cobertura: estaciones, fechas extremas y rango de valores): correcciones de una revisión del código y la fuente del río.** No cambia ninguna regla de §2–§4; fija lecturas que el texto dejaba abiertas.
  - *Fuente del río:* serie diaria de la DMH-DINAC, no incluida en el repositorio (leída de las páginas HTML hasta el 23/09/2026). Asunción = `DMH-2000086218` (desde 1904), Pilar = `DMH-2000086255` (desde 1932). Se usa el valor publicado; los cambios del cero se diagnostican (saltos de un día ≥ 0,5 m y medias por década) y se informan, **no se corrigen** salvo que la DMH documente el cambio.
  - *(a) 60 días:* se suman por año, entre marzo y agosto, sobre toda la serie (no dentro de un tramo). Un año con 60 días o más califica; todos los tramos que aportan días a ese año se unen en una sola bajante (un año = como mucho una bajante de la regla a). Las fechas son las del tramo unido resultante.
  - *Pilar ausente:* la lista de sensibilidades centrales es fija (u125, u175, ene_feb; p05, p15, a60, pilar). Si falta una, la estabilidad de un bloque queda **indeterminada** (NA), salvo que ya falle en las disponibles (FALSE). Lo mismo para la estabilidad del nivel.
  - *Niveles:* se separan dos columnas. «Nivel por conteo»: solo los conteos, para todas las combinaciones. «Nivel completo»: conteos más estabilidad y retiro de a uno, solo para la principal. La estabilidad del nivel entre definiciones compara el nivel por conteo.
  - *Combinaciones vacías:* una combinación sin piezas de un tipo, o sin ningún bloque, se informa con cero bloques; no desaparece del listado.
  - *Registro sep–ene:* no incluye los tramos que ya califican por la regla principal.
  - *Regresión del nivel:* un mes entra si tiene 20 días o más con dato (incluidos los interpolados). El corte estaba en el código anterior sin estar escrito; queda escrito aquí, antes de correr con el río real, y se informa como regla agregada.

- **2026-12-22 10:04 -03, después de conocer el cuadro de proporciones exportadas con Asunción: la sensibilidad (d) aplicada a los grupos de cosechas de soja.** Surgió de una revisión. No cambia ninguna regla.
  - Una cosecha tiene bajante si un bloque «solo bajante» o «mixto» de la combinación sequía principal × Pilar (`BLOQUES_SENSIBILIDADES.csv`) toca febrero a julio de su año comercial. Es la misma regla que con Asunción.
  - Se excluyen las mismas cosechas: las secas por la definición principal o por cualquier sensibilidad de la sequía. El período es el mismo, 2004–2025.
  - Salida: `SOJA_GRUPOS_PILAR.csv`, del final de `soja.R`.
