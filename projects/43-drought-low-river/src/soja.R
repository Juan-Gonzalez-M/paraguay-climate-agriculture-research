# soja.R — ítem 5: ¿la sequía hizo perder la cosecha o postergó la exportación? Descriptivo, sin estimar.
# Uso: Rscript src/soja.R   (desde la carpeta del proyecto; después de sequia.R y bloques.R).
# Fuentes (solo lectura): exportaciones mensuales de soja en granos, toneladas (anexo del Informe Económico del BCP,
# cuadro 46b); producción por campaña: USDA PSD (MY y = campaña y/y+1, desde 1960) y MAG (desde 2007/08).
# Año comercial de la cosecha H: febrero de H a enero de H+1 (los embarques arrancan fuerte en febrero; DEFINICIONES §6).
source("src/funciones.R")
# Insumos no incluidos: SOY_EXPORTS_CSV (columnas fecha, t) y CLIMATE_DATA_DIR (tablas de producción de USDA y MAG).
EXPO <- Sys.getenv("SOY_EXPORTS_CSV"); CL <- Sys.getenv("CLIMATE_DATA_DIR")
if (!nzchar(EXPO) || !nzchar(CL)) stop("Definir SOY_EXPORTS_CSV y CLIMATE_DATA_DIR.")

x <- fread(EXPO)[order(fecha)]
x <- x[, .(t = mean(t)), by = .(fecha = as.Date(fecha))]        # por si hubiera vintages repetidos
stopifnot(!anyDuplicated(x$fecha))
x[, cosecha := fifelse(month(fecha) >= 2, year(fecha), year(fecha) - 1L)]   # año comercial feb–ene
x[, mes_ac := (month(fecha) - 2L) %% 12L + 1L]                               # 1 = febrero ... 12 = enero

usda <- fread(file.path(CL, "agro_usda_psd_nacional.csv"))[variable == "usda_oilseed_soybean__production",
          .(cosecha = year(as.Date(fecha)) + 1L, prod_usda = valor * 1000)]
mag  <- unique(fread(file.path(CL, "agro_mag_departamental.csv"))[id_geo == "PY" & variable == "soja_produccion",
          .(cosecha = year(as.Date(fecha)) + 1L, prod_mag = valor)])

# Exportaciones acumuladas desde febrero de H: 3, 6 y 12 meses; y los 12 meses siguientes (feb H+1–ene H+2).
acu <- x[, .(n_meses = .N, x3 = sum(t[mes_ac <= 3]), x6 = sum(t[mes_ac <= 6]), x12 = sum(t)), by = cosecha]
acu <- acu[n_meses == 12]
tab <- Reduce(function(a, b) merge(a, b, by = "cosecha", all.x = TRUE), list(acu, usda, mag))
tab[, prod := fifelse(!is.na(prod_mag), prod_mag, prod_usda)]   # MAG cuando hay; si no, USDA
tab[, `:=`(fuente_prod = fifelse(!is.na(prod_mag), "MAG", "USDA"),
           r3 = x3 / prod, r6 = x6 / prod, r12 = x12 / prod)]
setorder(tab, cosecha)
tab[, `:=`(x12_sig = shift(x12, -1), prod_sig = shift(prod, -1))]
# Lo que se exporta de más al año siguiente, medido contra la producción de ese año: si la sequía solo postergó,
# r12 cae en H y r12 de H+1 queda por encima de lo habitual (se despacha stock de H).
tab[, r12_sig := x12_sig / prod_sig]

# Campañas secas por definición (principal y sensibilidades de la sequía), con el SPEI de la cosecha.
sp <- fread("salidas/spei3_ponderado_mensual.csv")[, fecha := as.Date(fecha)]
seq_def <- list(principal = list(u = -1.50, m = 2L), u100 = list(u = -1.00, m = 2L),
                u125 = list(u = -1.25, m = 2L), u175 = list(u = -1.75, m = 2L), ene_feb = list(u = -1.50, m = 1:2))
secas <- rbindlist(lapply(names(seq_def), function(k) {
  s <- sequia_campanias(sp, seq_def[[k]]$u, seq_def[[k]]$m); s <- as.data.table(s)[seca == TRUE]
  if (nrow(s)) s[, .(cosecha = as.integer(campania), definicion = k)] }))
sec_w <- secas[, .(defs_secas = paste(definicion, collapse = ";")), by = cosecha]
tab <- merge(tab, sec_w, by = "cosecha", all.x = TRUE)

# Días bajo el umbral del río (bajante principal, Asunción p10) en los 6 primeros meses del año comercial.
if (file.exists("salidas/BLOQUES.csv")) {
  bl <- fread("salidas/BLOQUES.csv")[, `:=`(ini = as.Date(ini), fin = as.Date(fin))]
  tab[, bajante_feb_jul := sapply(cosecha, function(H) {
    a <- as.Date(sprintf("%d-02-01", H)); b <- as.Date(sprintf("%d-07-31", H))
    any(bl$tipo %in% c("solo_bajante", "mixto") & bl$ini <= b & bl$fin >= a) })]
}

# Referencia "normal": mediana de las cosechas sin sequía (ninguna definición) y sin bajante en feb–jul, 2004–2025.
ref <- tab[is.na(defs_secas) & !bajante_feb_jul & cosecha %between% c(2004, 2025),
           lapply(.SD, median, na.rm = TRUE), .SDcols = c("r3", "r6", "r12", "r12_sig")]
fwrite(ref[, lapply(.SD, round, 3)], "salidas/SOJA_REFERENCIA.csv")
out <- tab[, .(cosecha, prod, fuente_prod, prod_usda, x3, x6, x12, r3 = round(r3, 3), r6 = round(r6, 3),
               r12 = round(r12, 3), r12_sig = round(r12_sig, 3), defs_secas, bajante_feb_jul)]
fwrite(out, "salidas/SOJA_COSECHAS.csv")

# Episodios: 2011/12 (cosecha 2012) y 2021/22 (cosecha 2022), y las campañas secas solo por sensibilidad.
ep <- out[!is.na(defs_secas) | cosecha %in% c(2012, 2022)]
cat("Referencia (mediana de cosechas normales 2004–2025):\n"); print(ref)
cat("\nCampañas secas por alguna definición:\n"); options(width = 200); print(ep)
cat("\nUnidades: suma anual de las toneladas en 1994, 2010, 2022, 2024:\n")
print(x[year(fecha) %in% c(1994, 2010, 2022, 2024), .(Mt = round(sum(t) / 1e6, 2)), by = .(anio = year(fecha))])

# Grupos de cosechas 2004–2025 (descriptivo): normales, solo bajante en feb–jul, secas por la principal, secas solo
# por una sensibilidad. Con la producción MAG/USDA y, aparte, solo con USDA (las dos fuentes difieren en 2022).
tab[, grupo := fifelse(grepl("principal", defs_secas), "seca_principal",
               fifelse(!is.na(defs_secas), "seca_solo_sensibilidad", fifelse(bajante_feb_jul, "solo_bajante_feb_jul", "normal")))]
setorder(tab, cosecha); tab[, prod_usda_sig := shift(prod_usda, -1)]   # fuera de los grupos (shift por año)
gr <- rbind(
  tab[cosecha %between% c(2004, 2025), .(produccion = "MAG si hay, si no USDA", n = .N, r3 = median(r3), r6 = median(r6),
      r12 = median(r12), r12_sig = median(r12_sig, na.rm = TRUE), cosechas = paste(cosecha, collapse = " ")), by = grupo],
  tab[cosecha %between% c(2004, 2025), .(produccion = "USDA", n = .N, r3 = median(x3 / prod_usda), r6 = median(x6 / prod_usda),
      r12 = median(x12 / prod_usda), r12_sig = median(x12_sig / prod_usda_sig, na.rm = TRUE),
      cosechas = paste(cosecha, collapse = " ")), by = grupo])
num <- c("r3", "r6", "r12", "r12_sig"); gr[, (num) := lapply(.SD, round, 3), .SDcols = num]
fwrite(gr[order(produccion, grupo)], "salidas/SOJA_GRUPOS.csv")
ep_usda <- tab[cosecha %in% c(2012, 2013, 2022, 2023), .(cosecha, r3_usda = round(x3 / prod_usda, 3), r6_usda = round(x6 / prod_usda, 3),
                                                         r12_usda = round(x12 / prod_usda, 3))]
fwrite(ep_usda, "salidas/SOJA_EPISODIOS_USDA.csv")
cat("\nGrupos (medianas):\n"); print(gr[order(produccion, grupo)]); cat("\nEpisodios con USDA:\n"); print(ep_usda)

# Sensibilidad (d) aplicada a los grupos (agregado 2026-12-22, DEFINICIONES «Agregados posteriores»): las bajantes de
# Pilar en lugar de las de Asunción. Misma regla (el bloque toca feb–jul del año comercial) y mismas exclusiones
# (cosechas secas por alguna definición de sequía); los bloques salen de BLOQUES_SENSIBILIDADES.csv (principal × pilar).
bp <- fread("salidas/BLOQUES_SENSIBILIDADES.csv")[def_sequia == "principal" & def_bajante == "pilar"]
stopifnot(nrow(bp) > 0)
bp[, `:=`(ini = as.Date(ini), fin = as.Date(fin))]
tab[, bajante_pilar := sapply(cosecha, function(H) {
  a <- as.Date(sprintf("%d-02-01", H)); b <- as.Date(sprintf("%d-07-31", H))
  any(bp$tipo %in% c("solo_bajante", "mixto") & bp$ini <= b & bp$fin >= a) })]
tab[, grupo_pilar := fifelse(grepl("principal", defs_secas), "seca_principal",
                     fifelse(!is.na(defs_secas), "seca_solo_sensibilidad", fifelse(bajante_pilar, "solo_bajante_feb_jul", "normal")))]
cp <- tab[cosecha %between% c(2004, 2025), .(cosecha, bajante_asuncion = bajante_feb_jul, bajante_pilar,
                                             grupo_asuncion = grupo, grupo_pilar, cambia = grupo != grupo_pilar)]
fwrite(cp, "salidas/SOJA_GRUPOS_PILAR.csv")
cat("\nGrupos con Pilar; cosechas que cambian de grupo o de bajante:\n")
print(cp[cambia | bajante_asuncion != bajante_pilar])
print(tab[cosecha %between% c(2004, 2025), .(n = .N, r3 = median(r3), r6 = median(r6), r12 = median(r12),
          r12_usda = median(x12 / prod_usda), cosechas = paste(cosecha, collapse = " ")), by = .(grupo = grupo_pilar)])
