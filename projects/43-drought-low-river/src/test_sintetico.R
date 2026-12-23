# test_sintetico.R — prueba las funciones con series inventadas cuyo resultado se conoce de antemano
# Uso: Rscript src/test_sintetico.R   (desde la carpeta del proyecto)
source("src/funciones.R")
ok <- 0L; fallas <- 0L
chk <- function(cond, msg) { if (isTRUE(cond)) ok <<- ok + 1L else { fallas <<- fallas + 1L; cat("FALLA:", msg, "\n") } }

# 1. doy365 y runs_of
chk(doy365(as.Date("2020-02-29")) == 59 && doy365(as.Date("2020-03-01")) == 60 && doy365(as.Date("2021-12-31")) == 365, "doy365")
r <- runs_of(c(TRUE, TRUE, FALSE, NA, TRUE)); chk(nrow(r) == 2 && r$fin[1] == 2 && r$ini[2] == 5, "runs_of")

# 2. nivel sintético: ciclo estacional + ruido, 1985–2026, con bajantes plantadas
set.seed(1)
f <- seq(as.Date("1985-01-01"), as.Date("2026-12-31"), by = "day")
niv <- data.table(fecha = f, nivel = 4 + 1.5 * sin(2 * pi * (doy365(f) - 60) / 365) + rnorm(length(f), 0, 0.3))
plant <- function(a, b, baja = 3) niv[fecha %between% as.Date(c(a, b)), nivel := nivel - baja]
plant("1995-04-01", "1995-05-20")            # A: 50 días en abr–may -> califica principal
plant("1998-03-01", "1998-03-20")            # B: 20 días -> no califica (salvo unión)
plant("2003-10-01", "2003-11-30")            # C: oct–nov -> solo sep_ene / anual
plant("2009-06-01", "2009-07-15"); plant("2009-08-20", "2009-09-30")  # D: dos tramos a 35 días -> se unen
plant("2014-07-01", "2015-03-31")            # E: bajante plurianual -> un solo tramo
plant("2011-03-01", "2011-08-31", 0.5)       # poco profunda: puede quedar bajo p15 pero no p5
niv <- niv[!(fecha %between% as.Date(c("2000-05-01", "2000-05-03")))]  # hueco de 3 días -> interpolado
niv <- rbind(niv, niv[fecha == as.Date("2001-01-01")])                 # duplicado
n <- preparar_nivel(niv)
chk(!anyDuplicated(n$fecha) && n[fecha == as.Date("2000-05-02"), interpolado], "preparar_nivel")
u10 <- percentil_estacional(n, 0.10)
chk(length(u10) == 365 && all(is.finite(u10)), "percentil_estacional")

tr <- califica_tramos(n, u10, "principal")
q <- tr[califica == TRUE]
inq <- function(d) any(as.Date(d) >= q$ini & as.Date(d) <= q$fin)
chk(inq("1995-04-15"), "A califica")
chk(!inq("1998-03-10"), "B no califica")
chk(!inq("2003-10-15"), "C no califica en principal")
d <- tr[ini <= as.Date("2009-06-10") & fin >= as.Date("2009-06-10")]
chk(nrow(d) == 1 && d$fin >= as.Date("2009-09-01") && d$califica, "D se une (brecha < 60) y califica")
e <- tr[ini <= as.Date("2014-08-01") & fin >= as.Date("2014-08-01")]
chk(nrow(e) == 1 && e$fin >= as.Date("2015-03-01"), "E plurianual en un solo tramo")
chk(any(califica_tramos(n, u10, "sep_ene")[califica == TRUE, ini <= as.Date("2003-10-15") & fin >= as.Date("2003-10-15")]), "C en sep_ene")
chk(any(califica_tramos(n, u10, "anual")[califica == TRUE, ini <= as.Date("2003-10-15") & fin >= as.Date("2003-10-15")]), "C en anual")
chk(!any(califica_tramos(n, u10, "a60")[califica == TRUE, ini <= as.Date("1995-04-15") & fin >= as.Date("1995-04-15")]), "A (50 días) no llega a 60 en a60")
chk(any(califica_tramos(n, u10, "a60")[califica == TRUE, ini <= as.Date("2014-08-01") & fin >= as.Date("2014-08-01")]), "E llega a 60 en a60")

# 3. sequía: SPEI sintético con campañas secas plantadas
fm <- seq(as.Date("1981-03-01"), as.Date("2026-08-01"), by = "month")
sp <- data.table(fecha = fm, spei = 0)
sp[format(fecha, "%Y-%m") %in% c("1996-02", "2005-02", "2006-02", "2010-02", "2016-01", "2016-02"), spei := -2]
sp[format(fecha, "%Y-%m") == "2016-02", spei := -1.2]
sc <- sequia_campanias(sp, -1.5)
chk(identical(sc[seca == TRUE, campania], c(1996L, 2005L, 2006L, 2010L)), "campañas secas")
chk(!1981L %in% sc$campania, "1981 sin febrero")
chk(sequia_campanias(sp, -1.5, 1:2)[campania == 2016, seca], "ene–feb promedio")
bs <- bloques_sequia(sc)
chk(nrow(bs) == 3 && bs[campanias == "2005;2006", .N] == 1, "une 2005 y 2006")

# 4. combinar: 1996 seca y bajante A (1995) a < 12 meses -> mixto; 2010 vs D (2009-06..09-30): 4 meses -> mixto
bb <- bloques_bajante(tr)
cb <- combinar_bloques(bs, bb)
chk(cb[ini <= as.Date("1995-04-15") & fin >= as.Date("1996-02-01"), tipo] == "mixto", "A + 1996 mixto")
chk(cb[grepl("2005", campanias_secas), tipo] == "solo_sequia", "2005–06 solo sequía")
chk(cb[ini <= as.Date("2014-08-01") & fin >= as.Date("2014-08-01"), tipo] == "solo_bajante", "E solo bajante")
chk(!any(duplicated(cb$bloque)), "un bloque por fila")
chk(cb[ini <= as.Date("2014-08-01") & fin >= as.Date("2014-08-01"), !toca_2019_2022], "E fuera de 2019–2022")

# 5. ENSO
om <- oni_mensual(data.table(year = 2000L, DJF = 1, JFM = 1, FMA = 0, MAM = 0, AMJ = 0, MJJ = 0, JJA = -1, JAS = -1, ASO = -1, SON = -1, OND = -1, NDJ = -1))
chk(fase_enso(as.Date("2000-01-01"), as.Date("2000-02-01"), om) == "nino" && fase_enso(as.Date("2000-07-01"), as.Date("2000-12-31"), om) == "nina", "fase_enso")


# 6. agregado del 21/12/2026
local({
  f <- seq(as.Date("2001-01-01"), as.Date("2002-12-31"), by = "day")
  n <- data.table(fecha = f, nivel = 5)[, doy := doy365(fecha)]
  n[fecha %between% as.Date(c("2001-03-01", "2001-03-30")), nivel := 1]   # 30 días en marzo
  n[fecha %between% as.Date(c("2001-07-01", "2001-07-30")), nivel := 1]   # 30 en julio, a > 60 días
  n[fecha %between% as.Date(c("2002-03-01", "2002-03-30")), nivel := 1]   # 2002: solo 30
  a <- califica_tramos(n, rep(2, 365), "a60")
  chk(a[califica == TRUE, .N] == 1 && a[califica == TRUE, ini] == as.Date("2001-03-01") &&
      a[califica == TRUE, fin] == as.Date("2001-07-30"), "a60 suma por año y une los tramos del año")
  chk(!any(a[ini >= as.Date("2002-01-01"), califica]), "a60: año con 30 no califica")
  v <- califica_tramos(data.table(fecha = f, nivel = 5)[, doy := doy365(fecha)], rep(2, 365), "principal")
  chk(nrow(v) == 0 && "califica" %in% names(v), "sin tramos: tabla vacía con columnas")
  bb0 <- bloques_bajante(v)
  cb0 <- combinar_bloques(bloques_sequia(data.table(campania = 2001L, spei_ind = -2, seca = TRUE)), bb0)
  chk(nrow(cb0) == 1 && cb0$tipo == "solo_sequia" && "nivel_min" %in% names(cb0), "sin bajantes: solo sequía con columnas del río")
  chk(nrow(combinar_bloques(bloques_sequia(data.table(campania = integer(), spei_ind = numeric(), seca = logical())), bb0)) == 0,
      "sin piezas: tabla vacía")
})

cat(sprintf("test_sintetico: %d ok, %d fallas\n", ok, fallas))
if (fallas) quit(status = 1)

# --- 20 días bajo + 10 arriba + 15 bajo (tramo unido) no es una racha de 30 ---
local({
  f <- seq(as.Date("2001-01-01"), as.Date("2001-12-31"), by = "day")
  n <- data.table(fecha = f, nivel = 5)[, doy := doy365(fecha)]
  n[fecha %between% c(as.Date("2001-04-01"), as.Date("2001-04-20")), nivel := 1]
  n[fecha %between% c(as.Date("2001-05-01"), as.Date("2001-05-15")), nivel := 1]
  ct <- califica_tramos(n, rep(2, 365), "principal")
  cat(if (nrow(ct) == 1 && !ct$califica) "ok" else "FALLA", "- racha no consecutiva no califica\n")
})
