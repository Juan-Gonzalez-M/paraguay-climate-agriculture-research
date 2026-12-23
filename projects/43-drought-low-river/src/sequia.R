# sequia.R — campañas secas y bloques de sequía (DEFINICIONES §2, §4), principal y sensibilidades
# Uso: Rscript src/sequia.R   (desde la carpeta del proyecto). Lee los derivados del proyecto 10; escribe en salidas/.
source("src/funciones.R")
RAIZ <- "../10-soybean-drought-yield/data/derived"
spei <- fread(file.path(RAIZ, "spei3_department.csv"))
area <- fread(file.path(RAIZ, "mag_soy_department.csv"))
dir.create("salidas", showWarnings = FALSE)

w <- pesos_soja(area)
cat("Pesos de área (2007/08–2011/12):\n"); print(w)
sp <- spei_ponderado(spei, w)
fwrite(sp, "salidas/spei3_ponderado_mensual.csv")

om <- if (file.exists("datos/oni.csv")) oni_mensual(fread("datos/oni.csv")) else NULL

defs <- list(
  principal   = list(u = -1.50, m = 2L),
  u100        = list(u = -1.00, m = 2L),
  u125        = list(u = -1.25, m = 2L),
  u175        = list(u = -1.75, m = 2L),
  ene_feb     = list(u = -1.50, m = 1:2)
)
camp <- rbindlist(lapply(names(defs), function(k) sequia_campanias(sp, defs[[k]]$u, defs[[k]]$m)[, definicion := k]))
fwrite(camp, "salidas/SEQUIA_CAMPANAS.csv")

bl <- rbindlist(lapply(names(defs), function(k) {
  b <- bloques_sequia(camp[definicion == k])
  if (!nrow(b)) return(NULL)
  b[, definicion := k]
  b[, toca_2019_2022 := ini <= as.Date("2022-12-31") & fin >= as.Date("2019-01-01")]
  b[, enso := if (is.null(om)) NA_character_ else fase_enso(ini - 31, fin, om)]  # DJF y JFM de cada campaña seca; NA sin datos/oni.csv
  b
}))
fwrite(bl, "salidas/SEQUIA_BLOQUES.csv")

cat("\nSPEI-3 ponderado de febrero por campaña (las campañas <= -1,0):\n")
print(camp[definicion == "principal" & spei_ind <= -1.0, .(campania, spei_feb = round(spei_ind, 2))])
cat("\nBloques de sequía por definición:\n")
print(bl[, .(definicion, campanias, spei_min = round(spei_min, 2), toca_2019_2022, enso)])
cat("\nResumen (bloques totales / fuera de 2019–2022 / fuera y desde 2006):\n")
print(bl[, .(total = .N, fuera_19_22 = sum(!toca_2019_2022),
             fuera_desde_2006 = sum(!toca_2019_2022 & ini >= as.Date("2006-01-01"))), by = definicion])
