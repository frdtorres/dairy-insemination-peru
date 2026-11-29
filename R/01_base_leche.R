# =============================================================================
# 01_base_leche.R  Productores de leche de vaca, ENA 2014-2025 (capítulo 400B)
# -----------------------------------------------------------------------------
# Qué hace : arma una fila por unidad agropecuaria y ronda con producción de
#            leche de vaca, vacas en ordeño, destino y precio por litro, y deja
#            constancia de qué nombre de variable se usó en cada ronda.
# Lee      : data/raw/ENA/<año>/*400B.{sav,dta}
# Escribe  : data/processed/leche_productor.csv
#            results/tables/01_quiebres.csv   variable usada por ronda
#            results/tables/01_rondas.csv     conteos por ronda
# Tarda    : unos 30 segundos
# =============================================================================

source("R/00_setup.R")

quiebres <- list()

una_ronda <- function(anio) {
  f <- buscar_cap(anio, "400b\\.(dta|sav|csv)$")
  if (is.na(f)) { message(anio, ": sin capitulo 400B"); return(NULL) }
  d <- leer(f)
  if (!"P411B" %in% names(d)) { message(anio, ": sin P411B"); return(NULL) }

  d <- d[num(P411B) == 1]                       # 1 = leche de vaca en todas las rondas
  if (!nrow(d)) { message(anio, ": sin leche de vaca"); return(NULL) }

  # El INEI cambia estos nombres entre rondas; se deja registro de cual se uso.
  quiebres[[as.character(anio)]] <<- data.table(
    anio     = anio,
    archivo  = basename(f),
    upm      = cual(d, "NSEGM", "CONGLOMERADO"),
    id_prod  = cual(d, "ID_PROD", "NSELUA"),
    estrato  = cual(d, "DOMINIO", "ESTRATO"),
    factor   = cual(d, "FACTOR_PRODUCTOR", "FACTOR"),
    produccion = cual(d, "P412B_CANT_1"),
    vacas    = cual(d, "P417B"),
    venta    = cual(d, "P413B_CANT_1", "P413B")
  )

  cant1 <- col(d, "P412B_CANT_1")
  cant2 <- col(d, "P412B_CANT_2")

  out <- data.table(
    anio     = anio,
    ccdd     = formatC(col(d, "CCDD"), width = 2, flag = "0", format = "d"),
    ubigeo   = paste0(formatC(col(d, "CCDD"), width = 2, flag = "0", format = "d"),
                      formatC(col(d, "CCPP"), width = 2, flag = "0", format = "d"),
                      formatC(col(d, "CCDI"), width = 2, flag = "0", format = "d")),
    depto    = col(d, "NOMBREDD", tipo = "chr"),
    prov_nom = col(d, "NOMBREPV", tipo = "chr"),
    region   = col_lab(d, "REGION"),
    # DOMINIO manda hasta 2022 porque ESTRATO viene vacio en el 98 % de las filas;
    # desde 2023 el INEI deja de publicar DOMINIO y ESTRATO si trae el dato completo
    estrato  = col(d, "DOMINIO", "ESTRATO", tipo = "chr"),
    codigo   = col(d, "CODIGO"),
    upm      = col(d, "NSEGM", "CONGLOMERADO", tipo = "chr"),
    id_prod  = col(d, "ID_PROD", "NSELUA", tipo = "chr"),
    ua       = col(d, "UA", tipo = "chr"),
    factor   = col(d, "FACTOR_PRODUCTOR", "FACTOR"),
    um       = col_lab(d, "P412B_UM"),
    prod_l   = cant1 + fifelse(is.na(cant2), 0, cant2 / 10),
    vacas    = col(d, "P417B"),
    venta    = col(d, "P413B_CANT_1", "P413B"),
    hogar    = col(d, "P414B_ENT",    "P414B"),
    derivado = col(d, "P415B_ENT",    "P415B"),
    otros    = col(d, "P416B_ENT",    "P416B"),
    precio_l = col(d, "P413B_PREUNT_1")
  )
  out[estrato == "", estrato := NA_character_]
  out[, id_ua := paste(ubigeo, upm, id_prod, ua, sep = "-")]
  out[]
}

base <- rbindlist(lapply(RONDAS, una_ronda), fill = TRUE)

# El rendimiento solo tiene sentido con produccion y vacas declaradas
base[, rend := fifelse(!is.na(prod_l) & !is.na(vacas) & vacas > 0, prod_l / vacas, NA_real_)]
base[, orient_venta := fifelse(!is.na(prod_l) & prod_l > 0, venta / prod_l, NA_real_)]
base[, orient_deriv := fifelse(!is.na(prod_l) & prod_l > 0, derivado / prod_l, NA_real_)]

fwrite(base, file.path(OUT, "leche_productor.csv"))

qb <- rbindlist(quiebres, fill = TRUE)[order(anio)]
fwrite(qb, file.path(TAB, "01_quiebres.csv"))

cat("\nFilas sin estrato, por condicion juridica (1 persona natural, 2 empresa)\n")
print(base[, .(sin_estrato = sum(is.na(estrato))), by = .(anio, codigo)][order(anio, codigo)])

resumen <- base[, .(productores = .N,
                    distritos    = uniqueN(ubigeo),
                    con_rend     = sum(!is.na(rend)),
                    rend_mediana = round(median(rend, na.rm = TRUE)),
                    venta_media  = round(mean(orient_venta, na.rm = TRUE), 3),
                    deriv_media  = round(mean(orient_deriv, na.rm = TRUE), 3)),
                by = anio][order(anio)]
fwrite(resumen, file.path(TAB, "01_rondas.csv"))

cat("\nProductores de leche de vaca por ronda\n"); print(resumen)
cat("\nQuiebres de nombres por ronda\n"); print(qb[, .(anio, upm, estrato, factor, vacas)])
cat("\nTotal filas:", nrow(base), " unidades:", uniqueN(base$id_ua), "\n")
