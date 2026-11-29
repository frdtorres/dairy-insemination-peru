# =============================================================================
# 05_territorio.R  Indicadores lecheros por departamento y provincia
# -----------------------------------------------------------------------------
# Qué hace : estima con el diseño muestral de cada ronda los indicadores del
#            visor territorial. El visor (Earth Engine o el local) solo los
#            muestra; no hace inferencia.
# Lee      : data/processed/leche_practicas.csv
#            data/external/geo/ig_distrito.geojson (solo si se escribe el visor)
# Escribe  : data/processed/indicadores_territorio.csv
#            results/tables/05_territorio.csv
#            webapp/data/geo_*.geojson  SOLO si ESCRIBIR_VISOR=1 en el entorno,
#            porque webapp/ es de otro flujo de trabajo y no se toca por defecto
# Tarda    : unos 2 minutos
# =============================================================================

source("R/00_setup.R")
suppressMessages({library(survey); library(sf)})
options(survey.lonely.psu = "adjust")

# Límites distritales copiados al proyecto (data/external/MANIFEST.tsv)
GEO <- file.path(EXT, "geo")
VENTANA <- 2021:2025

d <- fread(file.path(OUT, "leche_practicas.csv"), na.strings = c("NA", ""),
           colClasses = list(character = c("ubigeo", "estrato", "upm", "id_prod", "ua", "id_ua")))
d[, ubigeo := formatC(ubigeo, width = 6, flag = "0")]
d <- d[anio %in% VENTANA & !is.na(factor) & factor > 0 & !is.na(estrato)]

rec <- function(x, p = c(0.01, 0.99)) {
  q <- quantile(x, p, na.rm = TRUE)
  fifelse(x >= q[1] & x <= q[2], x, NA_real_)
}
d[, rend_rec := rec(rend)]
d[, precio_rec := rec(precio_l)]
d[, prod_rec := rec(prod_l, c(0, 0.99))]

d[, ccdd := substr(ubigeo, 1, 2)]
d[, ccpp := substr(ubigeo, 1, 4)]
d[, estrato_anio := paste(anio, estrato, sep = "_")]

MEDIAS <- c(rend = "rend_rec", vacas = "vacas", precio = "precio_rec",
            ia = "gen_ia", repr = "gen_repr", gen = "gen_alguna",
            ordeno = "ordeno", forraje = "forraje", balanceado = "balanceado",
            registros = "registros", rotacion = "rotacion",
            venta = "orient_venta", deriv = "orient_deriv")

dis <- function(dt) svydesign(ids = ~upm, strata = ~estrato_anio,
                              weights = ~factor, data = dt, nest = TRUE)

estimar <- function(dt, nivel) {
  dt <- dt[!is.na(get(nivel))]
  if (nrow(dt) < 10) return(NULL)
  by <- as.formula(paste0("~", nivel))

  out <- dt[, .(n = .N, distritos = uniqueN(ubigeo),
                nombre = names(sort(table(if (nivel == "ccdd") depto else prov_nom),
                                    decreasing = TRUE))[1]),
            by = c(nivel)]
  setnames(out, nivel, "cod")

  dt[, uno := 1]
  tot <- setDT(svyby(~uno, by, dis(dt), svytotal))
  out <- merge(out, tot[, .(cod = get(nivel), productores = round(uno))],
               by = "cod", all.x = TRUE)

  dp <- dt[!is.na(prod_rec)]
  if (nrow(dp) > 10) {
    lt <- setDT(svyby(~prod_rec, by, dis(dp), svytotal))
    out <- merge(out, lt[, .(cod = get(nivel), litros = round(prod_rec))],
                 by = "cod", all.x = TRUE)
  }

  for (etq in names(MEDIAS)) {
    v <- MEDIAS[[etq]]
    sub <- dt[!is.na(get(v))]
    if (nrow(sub) < 15) next
    r <- try(setDT(svyby(as.formula(paste0("~", v)), by, dis(sub), svymean, na.rm = TRUE)),
             silent = TRUE)
    if (inherits(r, "try-error")) next
    setnames(r, c(nivel, v, "se"), c("cod", etq, paste0("ee_", etq)), skip_absent = TRUE)
    dec <- if (etq %in% c("rend", "vacas", "precio")) 2 else 4
    for (cl in c(etq, paste0("ee_", etq))) r[[cl]] <- round(r[[cl]], dec)
    out <- merge(out, r[, c("cod", etq, paste0("ee_", etq)), with = FALSE],
                 by = "cod", all.x = TRUE)
  }
  out[, confiable := n >= 30]
  out[]
}

largo <- list()
for (nivel in c("ccdd", "ccpp")) {
  clave <- if (nivel == "ccdd") "departamento" else "provincia"
  for (a in c("todas", as.character(VENTANA))) {
    sub <- if (a == "todas") d else d[anio == as.integer(a)]
    r <- estimar(sub, nivel)
    if (is.null(r)) next
    largo[[paste(clave, a)]] <- cbind(nivel = clave, anio = a, r)
    cat(clave, a, ":", nrow(r), "unidades\n")
  }
}
tabla <- rbindlist(largo, fill = TRUE)
fwrite(tabla, file.path(OUT, "indicadores_territorio.csv"))
fwrite(tabla, file.path(TAB, "05_territorio.csv"))
cat("\nfilas:", nrow(tabla), " columnas:", ncol(tabla), "\n")

# Los GeoJSON del visor solo se reescriben a pedido: webapp/ pertenece a otro
# flujo de trabajo y una corrida del paper no debe tocarlo.
if (Sys.getenv("ESCRIBIR_VISOR") == "1") {
  g <- st_make_valid(st_read(file.path(GEO, "ig_distrito.geojson"), quiet = TRUE))
  g$ccdd <- substr(g$ubigeo, 1, 2)
  g$ccpp <- substr(g$ubigeo, 1, 4)
  escribir_geo <- function(clave, archivo, tol) {
    u <- aggregate(g[, "ubigeo"], by = list(cod = g[[clave]]), FUN = function(x) x[1])
    u <- st_simplify(u, dTolerance = tol, preserveTopology = TRUE)
    u$ubigeo <- NULL
    u <- st_transform(u, 4326)
    f <- file.path("webapp/data", archivo)
    if (file.exists(f)) file.remove(f)
    st_write(u, f, driver = "GeoJSON", quiet = TRUE,
             layer_options = c("COORDINATE_PRECISION=4", "RFC7946=YES"))
    cat(archivo, ":", nrow(u), "poligonos,", round(file.size(f) / 1024), "KB\n")
  }
  escribir_geo("ccdd", "geo_departamentos.geojson", 1500)
  escribir_geo("ccpp", "geo_provincias.geojson", 800)
}
