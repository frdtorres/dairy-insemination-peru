# =============================================================================
# 07_covariables.R  Controles del productor desde los capítulos 100, 400A, 500AB,
#                   700, 800 y 900, y puntos para la altitud
# -----------------------------------------------------------------------------
# Qué hace : arma una fila por unidad agropecuaria y ronda con:
#            - cap. 100: años en la actividad (P101) y superficie en ha (P104_SUP_ha)
#            - cap. 400A: cabezas de vacunos (P402A), vacunos muertos (P403A_7),
#              causas de muerte 2022+ (P403C_1 a _9), reproductores machos y
#              hembras de raza pura o mejorados (P406A, P406AA) y vacunación (P407A)
#            - cap. 500AB: prácticas que 02_ no arma (vacunas P501A_7, pasto
#              cultivado P501A_20, índices para elegir material genético P501A_16B)
#            - cap. 700: capacitación (P701) y asistencia técnica (P704)
#            - cap. 800: pertenece a una asociación o cooperativa (P801)
#            - cap. 900: solicitó y obtuvo crédito (P901, P902)
#            - BD espacial 2014-2018: altitud del conglomerado que publica el INEI
#            - carátula 2023-2025: coordenadas del segmento
# Lee      : data/raw/ENA/<año>/... (capítulos citados arriba)
# Escribe  : data/processed/covariables_productor.csv
#            data/processed/altitud_conglomerado_ine.csv  (2014-2018, del INEI)
#            data/processed/puntos_para_srtm.csv          (entrada de src/gee/altitud_srtm.py)
#            data/processed/distritos_ee.geojson          (entrada de src/gee/clima_distrito.py)
#            results/tables/07_cobertura_covariables.csv
# Tarda    : unos 3 minutos (el capítulo 100 de 2014-2022 es grande)
#
# Nota sobre la clave: los CSV del INEI (800 y 900 de 2021 en adelante) pierden
# los ceros a la izquierda de NSEGM, ID_PROD y UA al leerse como números. Por eso
# aquí la unión usa una clave numérica (ubigeo + enteros), id_num, que 08_
# reconstruye también para la base de leche.
# =============================================================================

source("R/00_setup.R")

ent <- function(x) suppressWarnings(as.integer(as.numeric(as.character(haven::zap_labels(x)))))

clave_num <- function(d) {
  ub <- sprintf("%02d%02d%02d", ent(col(d, "CCDD")), ent(col(d, "CCPP")), ent(col(d, "CCDI")))
  paste(ub, ent(col(d, "NSEGM", "CONGLOMERADO", tipo = "chr")),
        ent(col(d, "ID_PROD", "NSELUA", tipo = "chr")), ent(col(d, "UA", tipo = "chr")), sep = "-")
}

# Lee el capítulo y deja solo la clave y las columnas pedidas (con fallback de
# nombres). Si la ronda no trae el capítulo devuelve NULL.
leer_cap <- function(anio, patron, filtro = NULL, vars) {
  f <- buscar_cap(anio, patron)
  if (is.na(f)) return(NULL)
  d <- leer(f)
  if (!is.null(filtro)) d <- d[eval(filtro, d)]
  out <- data.table(anio = anio, id_num = clave_num(d))
  for (nm in names(vars)) out[[nm]] <- col(d, vars[[nm]])
  attr(out, "archivo") <- basename(f)
  out
}

# Agrega por unidad: en los capítulos con una fila por productor no cambia
# nada, y protege contra duplicados raros.
por_ua <- function(dt, fun = max) {
  if (is.null(dt) || !nrow(dt)) return(NULL)
  vs <- setdiff(names(dt), c("anio", "id_num"))
  dt[, lapply(.SD, function(x) if (all(is.na(x))) NA_real_ else fun(x, na.rm = TRUE)),
     by = .(anio, id_num), .SDcols = vs]
}

cobertura <- list()
una_ronda <- function(anio) {
  message("ronda ", anio)

  # Capítulo 100: el archivo cambia de nombre en 2023 (CAP100A_01)
  c100 <- leer_cap(anio, "(cap100_1|cap100a_01)\\.(dta|sav|csv)$",
                   vars = list(exper = "P101", sup_ha = "P104_SUP_HA"))

  # Capítulo 400A: inventario por especie; P401A == 1 es vacunos en todas las rondas
  inv <- leer_cap(anio, "400a_1\\.(dta|sav|csv)$", filtro = quote(num(P401A) == 1),
                  vars = list(cabezas = "P402A", muertes = c("P403A_7_ENT", "P403_7"),
                              mc_pastura = "P403C_1", mc_forraje = "P403C_2",
                              mc_agua = "P403C_3", mc_sanidad = "P403C_4",
                              mc_helada = "P403C_7", mc_estiaje = "P403C_8"))

  # Capítulo 400A_2: reproductores y vacunación por especie; P405A == 1 vacunos
  rep <- leer_cap(anio, "400a_2\\.(dta|sav|csv)$", filtro = quote(num(P405A) == 1),
                  vars = list(macho_puro = "P406A_1", macho_mejor = "P406A_2",
                              macho_criollo = "P406A_3", hembra_pura = "P406AA_1",
                              hembra_mejor = "P406AA_2", vacuna_bov = "P407A"))
  if (!is.null(rep)) for (v in setdiff(names(rep), c("anio", "id_num"))) rep[[v]] <- fifelse(rep[[v]] == 1, 1, fifelse(is.na(rep[[v]]), NA_real_, 0))

  pr <- leer_cap(anio, "500ab\\.(dta|sav|csv)$",
                 vars = list(vacunas = "P501A_7", pasto_cult = "P501A_20",
                             indices_gen = "P501A_16B"))
  if (!is.null(pr)) for (v in c("vacunas", "pasto_cult", "indices_gen")) pr[[v]] <- fifelse(pr[[v]] == 1, 1, fifelse(is.na(pr[[v]]), NA_real_, 0))

  c700 <- leer_cap(anio, "cap700\\.(dta|sav|csv)$", vars = list(capacit = "P701", asist_tec = "P704"))
  c800 <- leer_cap(anio, "cap800\\.(dta|sav|csv)$", vars = list(asociado = "P801"))
  c900 <- leer_cap(anio, "cap900\\.(dta|sav|csv)$", vars = list(solic_cred = "P901", obtuvo_cred = "P902"))
  # 1 = sí, 2 = no en el cuestionario: se recodifica a 0/1. Se asigna sobre el
  # objeto con nombre (un bucle sobre list(...) modificaría una copia).
  a01 <- function(x) fifelse(x == 1, 1, fifelse(is.na(x), NA_real_, 0))
  if (!is.null(c700)) { c700[, capacit := a01(capacit)]; c700[, asist_tec := a01(asist_tec)] }
  if (!is.null(c800)) c800[, asociado := a01(asociado)]
  if (!is.null(c900)) {
    # Crédito obtenido: solicitó (P901 = 1) y lo obtuvo (P902 = 1). Quien no
    # solicitó no tiene P902 y cuenta como 0.
    c900[, credito := fifelse(is.na(solic_cred), NA_real_,
                              fifelse(solic_cred == 1 & !is.na(obtuvo_cred) & obtuvo_cred == 1, 1, 0))]
    c900[, c("solic_cred", "obtuvo_cred") := NULL]
  }

  partes <- list(c100 = por_ua(c100), inv = por_ua(inv, sum), rep = por_ua(rep),
                 pr = por_ua(pr), c700 = por_ua(c700), c800 = por_ua(c800), c900 = por_ua(c900))
  cobertura[[as.character(anio)]] <<- data.table(
    anio = anio, modulo = names(partes),
    archivo = sapply(list(c100, inv, rep, pr, c700, c800, c900), function(x) if (is.null(x)) NA_character_ else attr(x, "archivo")),
    filas = sapply(partes, function(x) if (is.null(x)) 0L else nrow(x)))
  partes <- Filter(Negate(is.null), partes)
  Reduce(function(a, b) merge(a, b, by = c("anio", "id_num"), all = TRUE), partes)
}

cov <- rbindlist(lapply(RONDAS, una_ronda), fill = TRUE)
# Las causas de muerte se suman por especie en por_ua(); son indicadores 0/1
for (v in grep("^mc_", names(cov), value = TRUE)) cov[[v]] <- fifelse(is.na(cov[[v]]), NA_real_, as.numeric(cov[[v]] >= 1 & cov[[v]] < 9))
fwrite(cov, file.path(OUT, "covariables_productor.csv"))

cob <- rbindlist(cobertura)
fwrite(cob, file.path(TAB, "07_cobertura_covariables.csv"))
print(dcast(cob, modulo ~ anio, value.var = "filas"))

# -----------------------------------------------------------------------------
# Altitud. 2014-2018: la BD espacial del INEI trae ALTITUD por conglomerado.
# 2023-2025: la carátula trae latitud y longitud del segmento, sin altitud; se
# extrae SRTM en src/gee/altitud_srtm.py. Para validar la extracción también se
# mandan los puntos 2014-2018 y se compara con la altitud del INEI.
# -----------------------------------------------------------------------------
esp <- rbindlist(lapply(2014:2018, function(y) {
  f <- buscar_cap(y, "espacial\\.(dta|sav)$")
  d <- leer(f)
  data.table(anio = y,
             ubigeo = sprintf("%06d", ent(col(d, "UBIGEO"))),
             upm = ent(col(d, "CONGLOMERADO", "CONGLOME", tipo = "chr")),
             lat = col(d, "LATITUD"), lon = col(d, "LONGITUD"), alt_ine = col(d, "ALTITUD"))
}))
esp <- unique(esp, by = c("anio", "ubigeo", "upm"))
fwrite(esp, file.path(OUT, "altitud_conglomerado_ine.csv"))

car <- rbindlist(lapply(2023:2025, function(y) {
  f <- buscar_cap(y, "caratula\\.(dta|sav|csv)$")
  d <- leer(f)
  data.table(anio = y,
             ubigeo = sprintf("%02d%02d%02d", ent(col(d, "CCDD")), ent(col(d, "CCPP")), ent(col(d, "CCDI"))),
             upm = ent(col(d, "NSEGM", tipo = "chr")),
             lat = col(d, "LATITUD"), lon = col(d, "LONGITUD"))
}))
car <- unique(car[!is.na(lat) & !is.na(lon)], by = c("anio", "ubigeo", "upm"))

puntos <- rbind(esp[!is.na(lat) & !is.na(lon), .(anio, ubigeo, upm, lat, lon, fuente = "ine_bd_espacial")],
                car[, .(anio, ubigeo, upm, lat, lon, fuente = "caratula_segmento")])
puntos[, id_punto := .I]
fwrite(puntos, file.path(OUT, "puntos_para_srtm.csv"))
cat("\nPuntos para SRTM:", nrow(puntos), "\n"); print(puntos[, .N, by = .(anio, fuente)])

# -----------------------------------------------------------------------------
# Distritos simplificados para Earth Engine (src/gee/clima_distrito.py): NDVI de
# estación seca y días de helada por distrito. Se simplifican a ~500 m porque
# los límites completos (47 MB) no caben en una llamada a la API.
# -----------------------------------------------------------------------------
suppressMessages(library(sf))
sf_use_s2(FALSE)
g <- st_make_valid(st_read(file.path(EXT, "geo", "ig_distrito.geojson"), quiet = TRUE))
g <- st_transform(st_simplify(st_transform(g[, "ubigeo"], 32718), dTolerance = 500, preserveTopology = TRUE), 4326)
f_ee <- file.path(OUT, "distritos_ee.geojson")
if (file.exists(f_ee)) file.remove(f_ee)
st_write(g, f_ee, quiet = TRUE, layer_options = c("COORDINATE_PRECISION=4", "RFC7946=YES"))
cat("distritos para Earth Engine:", nrow(g), round(file.size(f_ee) / 1e6, 1), "MB\n")
guardar_sesion("07_covariables")
