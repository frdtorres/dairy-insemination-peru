# =============================================================================
# 06_gee_export.R  Shapefiles para subir a Google Earth Engine (visor)
# -----------------------------------------------------------------------------
# Qué hace : prepara los assets del visor de Earth Engine. No entra al paper:
#            00_run_all.R solo lo corre si ESCRIBIR_VISOR=1.
#
# Earth Engine acepta shapefile o CSV, no GeoJSON, y el shapefile corta los
# nombres de campo a 10 caracteres. Por eso los indicadores van con nombres
# cortos, documentados en gee/DICCIONARIO_CAMPOS.md, que el script de la app
# vuelve a traducir a texto legible.
#
# Lee      : data/processed/indicadores_territorio.csv
#            data/external/geo/ig_distrito.geojson
# Escribe  : gee/upload/leche_departamentos.zip y leche_provincias.zip
# Tarda    : unos 30 segundos
# =============================================================================

source("R/00_setup.R")
suppressMessages({library(sf)})

# Límites distritales copiados al proyecto (data/external/MANIFEST.tsv)
GEO <- file.path(EXT, "geo")
ANIOS <- c("todas", "2021", "2022", "2023", "2024", "2025")   # indice 0 a 5

CODIGO <- c(rend = "r", ia = "i", repr = "p", gen = "g", ordeno = "o",
            forraje = "f", balanceado = "b", registros = "s", rotacion = "t",
            venta = "v", deriv = "d", vacas = "k", precio = "c")

tab <- fread(file.path(OUT, "indicadores_territorio.csv"), colClasses = list(character = "cod"))

ancho <- function(nivel_txt) {
  t <- tab[nivel == nivel_txt]
  base <- unique(t[anio == "todas", .(cod, nombre)])
  for (i in seq_along(ANIOS)) {
    a <- ANIOS[i]; suf <- i - 1L
    ti <- t[anio == a]
    if (!nrow(ti)) next
    cols <- c(cod = "cod", setNames(names(CODIGO), names(CODIGO)))
    sel <- ti[, .(cod, n, productores, litros)]
    setnames(sel, c("n", "productores", "litros"),
             paste0(c("n", "pr", "lt"), suf))
    base <- merge(base, sel, by = "cod", all.x = TRUE)
    for (ind in names(CODIGO)) {
      if (!ind %in% names(ti)) next
      s <- ti[, c("cod", ind, paste0("ee_", ind)), with = FALSE]
      setnames(s, 2:3, paste0(c(CODIGO[[ind]], paste0("e", CODIGO[[ind]])), suf))
      base <- merge(base, s, by = "cod", all.x = TRUE)
    }
  }
  base
}

g <- st_make_valid(st_read(file.path(GEO, "ig_distrito.geojson"), quiet = TRUE))
g$ccdd <- substr(g$ubigeo, 1, 2)
g$ccpp <- substr(g$ubigeo, 1, 4)

exportar <- function(clave, nivel_txt, nombre_zip, tol) {
  u <- aggregate(g[, "ubigeo"], by = list(cod = g[[clave]]), FUN = function(x) x[1])
  u <- st_simplify(u, dTolerance = tol, preserveTopology = TRUE)
  u$ubigeo <- NULL
  u <- st_transform(u, 4326)
  u <- merge(u, ancho(nivel_txt), by = "cod", all.x = TRUE)
  u$dep <- substr(u$cod, 1, 2)   # para el filtro por departamento en la app

  dir <- file.path("gee/upload", nombre_zip)
  unlink(dir, recursive = TRUE); dir.create(dir, recursive = TRUE)
  shp <- file.path(dir, paste0(nombre_zip, ".shp"))
  st_write(u, shp, quiet = TRUE, delete_dsn = TRUE)

  zipf <- file.path("gee/upload", paste0(nombre_zip, ".zip"))
  if (file.exists(zipf)) file.remove(zipf)
  utils::zip(zipf, list.files(dir, full.names = TRUE), flags = "-qj")
  unlink(dir, recursive = TRUE)
  cat(nombre_zip, ":", nrow(u), "poligonos,", ncol(u) - 1, "campos,",
      round(file.size(zipf) / 1024), "KB\n")
  names(u)
}

campos_dep  <- exportar("ccdd", "departamento", "leche_departamentos", 1500)
campos_prov <- exportar("ccpp", "provincia",    "leche_provincias",     800)

cat("\ncampos del shapefile de provincias:\n")
print(setdiff(campos_prov, "geometry"))
