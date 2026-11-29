# =============================================================================
# 02_practicas.R  Prácticas pecuarias y mejoramiento genético (capítulo 500AB)
# -----------------------------------------------------------------------------
# Qué hace : arma la adopción de técnicas genéticas, de alimentación y manejo,
#            y los años desde la adopción, para todas las rondas.
# Lee      : data/raw/ENA/<año>/*500AB.{sav,dta}
# Escribe  : data/processed/practicas_productor.csv
#            results/tables/02_cobertura_practicas.csv   qué se preguntó cada ronda
# Tarda    : unos 40 segundos
#
# Quiebres que obligan a armonizar:
#   2014-2019  22 practicas, una sola de mejoramiento genetico (P501A_16), sin años
#   2021        6 practicas, solo de pastos, con años (P501AA_*)
#   2022-2025  30 practicas, el mejoramiento genetico se abre en tres tecnicas
#              (16C inseminacion artificial, 16D reproductores mejorados,
#               16E transferencia de embriones) y todas traen años de adopcion
# =============================================================================

source("R/00_setup.R")

si <- function(x) fifelse(num(x) == 1, 1, fifelse(is.na(num(x)), NA_real_, 0))

cobertura <- list()

una_ronda <- function(anio) {
  f <- buscar_cap(anio, "500ab\\.(dta|sav|csv)$")
  if (is.na(f)) { message(anio, ": sin capitulo 500AB"); return(NULL) }
  d <- leer(f)

  tiene <- function(v) v %in% names(d)

  # Mejoramiento genetico: una sola pregunta antes de 2022, tres desde 2022
  gen_ia   <- if (tiene("P501A_16C")) si(d$P501A_16C) else rep(NA_real_, nrow(d))
  gen_repr <- if (tiene("P501A_16D")) si(d$P501A_16D) else rep(NA_real_, nrow(d))
  gen_emb  <- if (tiene("P501A_16E")) si(d$P501A_16E) else rep(NA_real_, nrow(d))
  gen_unic <- if (tiene("P501A_16"))  si(d$P501A_16)  else rep(NA_real_, nrow(d))

  gen_alguna <- if (tiene("P501A_16")) gen_unic else
    pmax(gen_ia, gen_repr, gen_emb, na.rm = TRUE)

  out <- data.table(
    anio    = anio,
    ubigeo  = paste0(formatC(col(d, "CCDD"), width = 2, flag = "0", format = "d"),
                     formatC(col(d, "CCPP"), width = 2, flag = "0", format = "d"),
                     formatC(col(d, "CCDI"), width = 2, flag = "0", format = "d")),
    upm     = col(d, "NSEGM", "CONGLOMERADO", tipo = "chr"),
    id_prod = col(d, "ID_PROD", "NSELUA", tipo = "chr"),
    ua      = col(d, "UA", tipo = "chr"),
    factor  = col(d, "FACTOR_PRODUCTOR", "FACTOR"),

    gen_alguna = gen_alguna,
    gen_ia     = gen_ia,
    gen_repr   = gen_repr,
    gen_emb    = gen_emb,

    # alimentacion y manejo, presentes en casi todas las rondas
    forraje   = if (tiene("P501A_15"))  si(d$P501A_15)  else NA_real_,
    balanceado= if (tiene("P501A_15A")) si(d$P501A_15A) else NA_real_,
    sales     = if (tiene("P501A_14"))  si(d$P501A_14)  else NA_real_,
    registros = if (tiene("P501A_16A")) si(d$P501A_16A) else NA_real_,
    ordeno    = if (tiene("P501A_16F")) si(d$P501A_16F) else NA_real_,
    rotacion  = if (tiene("P501A_17"))  si(d$P501A_17)  else NA_real_,
    agua_cal  = if (tiene("P501A_12"))  si(d$P501A_12)  else NA_real_,

    # años desde la adopcion (solo 2022-2025 para genetica)
    ia_anios   = if (tiene("P501AA_16C")) num(d$P501AA_16C) else NA_real_,
    repr_anios = if (tiene("P501AA_16D")) num(d$P501AA_16D) else NA_real_,
    emb_anios  = if (tiene("P501AA_16E")) num(d$P501AA_16E) else NA_real_,
    forr_anios = if (tiene("P501AA_15"))  num(d$P501AA_15)  else NA_real_,
    orde_anios = if (tiene("P501AA_16F")) num(d$P501AA_16F) else NA_real_
  )
  out[, id_ua := paste(ubigeo, upm, id_prod, ua, sep = "-")]

  cobertura[[as.character(anio)]] <<- data.table(
    anio = anio, archivo = basename(f), filas = nrow(d),
    n_practicas = sum(grepl("^P501A_", names(d))),
    n_con_anios = sum(grepl("^P501AA_", names(d))),
    gen_abierta = tiene("P501A_16C"),
    gen_unica   = tiene("P501A_16"),
    ordeno      = tiene("P501A_16F"))
  out[]
}

prac <- rbindlist(lapply(RONDAS, una_ronda), fill = TRUE)
fwrite(prac, file.path(OUT, "practicas_productor.csv"))

cob <- rbindlist(cobertura, fill = TRUE)[order(anio)]
fwrite(cob, file.path(TAB, "02_cobertura_practicas.csv"))

cat("\nCobertura del capitulo 500AB por ronda\n"); print(cob)
cat("\nAdopcion sin ponderar, entre todos los productores pecuarios\n")
print(prac[, .(n = .N,
               gen = round(mean(gen_alguna, na.rm = TRUE), 3),
               ia  = round(mean(gen_ia,     na.rm = TRUE), 3),
               forraje = round(mean(forraje, na.rm = TRUE), 3),
               ordeno  = round(mean(ordeno,  na.rm = TRUE), 3)), by = anio][order(anio)])
