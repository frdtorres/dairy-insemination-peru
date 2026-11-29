# =============================================================================
# 08_base_analitica.R  Base de estimación del paper
# -----------------------------------------------------------------------------
# Qué hace : une la base de leche y prácticas (03_) con los controles (07_) y la
#            altitud, define el resultado (log de litros por vaca y año,
#            recortado al 1-99 DENTRO de cada ronda), los tratamientos, los
#            tramos de años desde la adopción y el diseño muestral.
# Lee      : data/processed/leche_practicas.csv, covariables_productor.csv,
#            altitud_conglomerado_ine.csv
#            data/raw/ENA/<año>/*400B*  (valor de venta, para el precio por litro)
#            data/external/altitud/altitud_srtm_puntos.csv (src/gee/altitud_srtm.py)
#            data/external/clima/clima_distrito_ronda.csv (src/gee/clima_distrito.py)
# Escribe  : data/processed/base_analitica.csv
#            results/tables/08_muestra.csv          tamaños y cobertura por ronda
#            results/tables/08_altitud_validacion.csv  SRTM contra INEI, 2014-2018
#            results/tables/08_descriptivos.csv(.tex) medias ponderadas por grupo
# Tarda    : alrededor de 1 minuto
# =============================================================================

source("R/00_setup.R")
suppressMessages(library(survey))
options(survey.lonely.psu = "adjust")

ent <- function(x) suppressWarnings(as.integer(as.numeric(as.character(x))))

d <- fread(file.path(OUT, "leche_practicas.csv"), na.strings = c("NA", ""),
           colClasses = list(character = c("ubigeo", "estrato", "upm", "id_prod", "ua", "id_ua")))
d[, ubigeo := formatC(ubigeo, width = 6, flag = "0")]
d[, ccdd := substr(ubigeo, 1, 2)]
# Clave numérica, la misma que arma 07_ (los CSV del INEI pierden ceros)
p <- tstrsplit(d$id_ua, "-", fixed = TRUE)
d[, id_num := paste(ubigeo, ent(p[[2]]), ent(p[[3]]), ent(p[[4]]), sep = "-")]
d[, upm_num := ent(upm)]

cov <- fread(file.path(OUT, "covariables_productor.csv"))
stopifnot(!anyDuplicated(cov, by = c("anio", "id_num")))
n0 <- nrow(d)
d <- merge(d, cov, by = c("anio", "id_num"), all.x = TRUE)
stopifnot(nrow(d) == n0)

# Comprobación con la librería propia: faperu::fa_key() arma la misma clave de
# unidad agropecuaria que este proyecto. Se verifica en una ronda reciente.
if (requireNamespace("faperu", quietly = TRUE)) {
  f <- buscar_cap(2025, "400b\\.(dta|sav|csv)$")
  b <- leer(f)[num(P411B) == 1]
  k1 <- faperu::fa_key(b, "ena")
  k2 <- paste(sprintf("%02d%02d%02d", ent(b$CCDD), ent(b$CCPP), ent(b$CCDI)),
              as.character(b$NSEGM), as.character(b$ID_PROD), as.character(b$UA), sep = "-")
  cat("faperu::fa_key coincide con la clave del proyecto en 2025:", mean(k1 == k2), "\n")
}

# -----------------------------------------------------------------------------
# Precio por litro. 01_ guardó solo la parte entera del precio unitario
# (P413B_PREUNT_1), que redondea casi todo a 1 sol. Para el retorno en soles se
# usa valor de la venta / litros vendidos, que no tiene ese problema.
# -----------------------------------------------------------------------------
precio <- rbindlist(lapply(RONDAS, function(y) {
  f <- buscar_cap(y, "400b\\.(dta|sav|csv)$")
  b <- leer(f)
  if (!"P411B" %in% names(b)) return(NULL)
  b <- b[num(P411B) == 1]
  q <- col(b, "P413B_CANT_1", "P413B") + fifelse(is.na(col(b, "P413B_CANT_2")), 0, col(b, "P413B_CANT_2") / 10)
  data.table(anio = y,
             id_num = paste(sprintf("%02d%02d%02d", ent(col(b, "CCDD")), ent(col(b, "CCPP")), ent(col(b, "CCDI"))),
                            ent(col(b, "NSEGM", "CONGLOMERADO", tipo = "chr")),
                            ent(col(b, "ID_PROD", "NSELUA", tipo = "chr")), ent(col(b, "UA", tipo = "chr")), sep = "-"),
             valor_venta = col(b, "P413B_VAL"), litros_venta = q)
}))
precio <- precio[, .(valor_venta = sum(valor_venta, na.rm = TRUE), litros_venta = sum(litros_venta, na.rm = TRUE)), by = .(anio, id_num)]
d <- merge(d, precio, by = c("anio", "id_num"), all.x = TRUE)
d[, precio_lt := fifelse(litros_venta > 0 & valor_venta > 0, valor_venta / litros_venta, NA_real_)]
# Precios por fuera de 0,3 a 5 soles por litro son errores de unidad (venta en
# baldes o en miles); se dejan fuera solo del precio, no de la muestra.
d[!(precio_lt >= 0.3 & precio_lt <= 5), precio_lt := NA_real_]

# -----------------------------------------------------------------------------
# Altitud
# -----------------------------------------------------------------------------
ine <- fread(file.path(OUT, "altitud_conglomerado_ine.csv"), colClasses = list(character = "ubigeo"))
d <- merge(d, ine[, .(anio, ubigeo, upm_num = upm, alt_ine)], by = c("anio", "ubigeo", "upm_num"), all.x = TRUE)

f_srtm <- file.path(EXT, "altitud", "altitud_srtm_puntos.csv")
val <- NULL
if (file.exists(f_srtm)) {
  srtm <- fread(f_srtm, colClasses = list(character = "ubigeo"))
  seg <- srtm[fuente == "caratula_segmento", .(anio, ubigeo, upm_num = upm, alt_srtm)]
  seg <- unique(seg, by = c("anio", "ubigeo", "upm_num"))
  d <- merge(d, seg, by = c("anio", "ubigeo", "upm_num"), all.x = TRUE)
  # Validación: SRTM contra la altitud que publica el INEI en 2014-2018
  v <- merge(srtm[fuente == "ine_bd_espacial", .(anio, ubigeo, upm, alt_srtm)],
             ine[, .(anio, ubigeo, upm, alt_ine)], by = c("anio", "ubigeo", "upm"))
  v <- v[!is.na(alt_srtm) & !is.na(alt_ine)]
  val <- data.table(puntos = nrow(v), correlacion = round(cor(v$alt_srtm, v$alt_ine), 4),
                    dif_mediana_m = round(median(v$alt_srtm - v$alt_ine), 1),
                    dif_abs_mediana_m = round(median(abs(v$alt_srtm - v$alt_ine)), 1),
                    p90_dif_abs_m = round(quantile(abs(v$alt_srtm - v$alt_ine), 0.9), 1))
  fwrite(val, file.path(TAB, "08_altitud_validacion.csv"))
  print(val)
} else {
  warning("Falta ", f_srtm, ": corre src/gee/altitud_srtm.py. Sigo sin altitud 2023-2025.")
  d[, alt_srtm := NA_real_]
}

# Altitud del punto de muestreo: INEI en 2014-2018, SRTM del segmento en
# 2023-2025. Para 2019, 2021 y 2022 el INEI no publica coordenadas; se usa la
# mediana distrital de los puntos medidos en las otras rondas (el distrito es
# el mismo marco), y se marca la fuente para poder excluirla en robustez.
d[, altitud := fcoalesce(as.numeric(alt_ine), as.numeric(alt_srtm))]
d[, alt_fuente := fifelse(!is.na(alt_ine), "INEI punto", fifelse(!is.na(alt_srtm), "SRTM punto", NA_character_))]
med_dist <- d[!is.na(altitud), .(alt_dist = median(altitud)), by = ubigeo]
d <- merge(d, med_dist, by = "ubigeo", all.x = TRUE)
d[is.na(altitud) & !is.na(alt_dist), `:=`(altitud = alt_dist, alt_fuente = "mediana distrital")]
d[, alt_banda := cut(altitud, c(-Inf, 2300, 3500, Inf), labels = c("<2300 m", "2300-3500 m", ">3500 m"), right = FALSE)]

# NDVI de estación seca y días de helada del periodo de referencia, por
# distrito y ronda (src/gee/clima_distrito.py). Si no se extrajo, quedan en NA.
f_cl <- file.path(EXT, "clima", "clima_distrito_ronda.csv")
if (file.exists(f_cl)) {
  cl <- fread(f_cl, colClasses = list(character = "ubigeo"))
  d <- merge(d, cl, by = c("anio", "ubigeo"), all.x = TRUE)
} else {
  d[, `:=`(ndvi_seco = NA_real_, heladas = NA_real_)]
}

# -----------------------------------------------------------------------------
# Resultado, tratamientos y controles
# -----------------------------------------------------------------------------
# Recorte 1-99 por ronda: la ronda 2019 tiene otra distribución (ver 14_) y un
# recorte común la deformaría frente a las demás.
d[, rend_r := {
  q <- quantile(rend, c(0.01, 0.99), na.rm = TRUE)
  fifelse(!is.na(rend) & rend >= q[1] & rend <= q[2], rend, NA_real_)
}, by = anio]
d[, ly := log(rend_r)]

d[, hato := pmax(fcoalesce(cabezas, vacas), vacas, na.rm = TRUE)]
d[, l_hato := log(hato)]
d[, l_vacas := log(vacas)]
d[, puno := as.integer(ccdd == "21")]
d[, region := fifelse(grepl("^cos", tolower(region)), "Coast",
             fifelse(grepl("^sie", tolower(region)), "Highlands",
             fifelse(grepl("^sel", tolower(region)), "Amazon", NA_character_)))]
d[, depto_cod := ccdd]
d[, upm_anio := paste(anio, upm, sep = "_")]
d[, estrato_anio := paste(anio, estrato, sep = "_")]

# Desde 2022 el genético sale de tres técnicas; "alguna" es cualquiera de ellas.
# Antes de 2022 es la única pregunta P501A_16 (02_ ya lo armó así).
d[, gen_any := gen_alguna]

# Tramos de años desde la adopción. Los 10 casos con 0 años (menos de un año)
# van al primer tramo; en 03_ habían caído en "sin IA" por el corte en (-1,0].
tramo <- function(adopta, anios) {
  t <- cut(anios, c(-Inf, 2, 5, 10, Inf), labels = c("0-2", "3-5", "6-10", "11+"))
  t <- factor(fifelse(adopta == 0, "none", as.character(t)), levels = c("none", "0-2", "3-5", "6-10", "11+"))
  t
}
d[, ia_tramo := tramo(gen_ia, ia_anios)]
d[, repr_tramo := tramo(gen_repr, repr_anios)]
d[, ia_antiguo := fifelse(gen_ia == 1 & !is.na(ia_anios), as.integer(ia_anios >= 3), NA_integer_)]
d[, repr_antiguo := fifelse(gen_repr == 1 & !is.na(repr_anios), as.integer(repr_anios >= 3), NA_integer_)]

# Causas de muerte: NA cuando no hubo muertes; para describir se deja en 0
for (v in grep("^mc_", names(d), value = TRUE)) d[!is.na(muertes) & muertes == 0 & is.na(get(v)), (v) := 0]

# Universo de estimación: personas naturales con diseño completo (las empresas
# son otro marco y no tienen estrato) y rendimiento dentro del recorte.
d[, en_diseno := !is.na(factor) & factor > 0 & !is.na(estrato) & estrato != ""]
d[, en_muestra := en_diseno & !is.na(ly)]

fwrite(d, file.path(OUT, "base_analitica.csv"))

# -----------------------------------------------------------------------------
# Tamaño de muestra y cobertura de cada pieza, por ronda
# -----------------------------------------------------------------------------
mu <- d[, .(productores_leche = .N, en_diseno = sum(en_diseno), con_rend_recortado = sum(en_muestra),
            con_gen = sum(en_muestra & !is.na(gen_any)), con_ia = sum(en_muestra & !is.na(gen_ia)),
            con_anios_ia = sum(en_muestra & gen_ia %in% 1 & !is.na(ia_anios)),
            ia_sin_anios = sum(en_muestra & gen_ia %in% 1 & is.na(ia_anios)),
            con_hato = sum(en_muestra & !is.na(cabezas)), con_asist = sum(en_muestra & !is.na(asist_tec)),
            con_asoc = sum(en_muestra & !is.na(asociado)), con_credito = sum(en_muestra & !is.na(credito)),
            con_altitud = sum(en_muestra & !is.na(altitud)),
            alt_punto = sum(en_muestra & alt_fuente %in% c("INEI punto", "SRTM punto")),
            con_precio = sum(en_muestra & !is.na(precio_lt)),
            distritos = uniqueN(ubigeo[en_muestra])), by = anio][order(anio)]
fwrite(mu, file.path(TAB, "08_muestra.csv"))
print(mu)

# -----------------------------------------------------------------------------
# Descriptivos ponderados 2022-2025 por adopción de IA (tabla 1 del paper)
# -----------------------------------------------------------------------------
s <- d[en_muestra & anio >= 2022 & !is.na(gen_ia)]
ds <- svydesign(ids = ~upm_anio, strata = ~estrato_anio, weights = ~factor, data = s, nest = TRUE)
vars <- c(rend_r = "Milk yield (L/cow/year)", vacas = "Cows milked", hato = "Cattle head",
          gen_repr = "Improved sires", forraje = "Stores forage", balanceado = "Concentrate feed",
          sales = "Mineral supplements", ordeno = "Good milking practices", registros = "Production records",
          rotacion = "Paddock rotation", vacunas = "Vaccinates", asist_tec = "Technical assistance (3 y)",
          asociado = "Member of association", credito = "Obtained credit (12 m)", altitud = "Altitude (m)",
          precio_lt = "Milk price (S/ per L)")
# Con casi 7 000 estratos cada estimación de varianza tarda; por eso las
# variables sin faltantes van juntas en una sola llamada a svyby (covmat = TRUE)
# y la diferencia entre grupos sale de svycontrast.
completas <- names(vars)[!sapply(names(vars), function(v) anyNA(s[[v]]))]
bloques <- c(list(completas), as.list(setdiff(names(vars), completas)))
desc <- rbindlist(lapply(bloques, function(vs) {
  sub <- if (length(vs) == 1 && anyNA(s[[vs]])) subset(ds, !is.na(s[[vs]])) else ds
  mm <- svyby(reformulate(vs), ~gen_ia, sub, svymean, na.rm = TRUE, covmat = TRUE)
  cf <- coef(mm); se <- sqrt(diag(vcov(mm))); nm <- names(cf); k <- length(vs)
  rbindlist(lapply(seq_len(k), function(i) {
    # Los coeficientes se llaman "0:var" y "1:var"; se ubican por nombre
    # con una sola variable svyby los llama solo "0" y "1"
    i0 <- match(paste0("0:", vs[i]), nm); i1 <- match(paste0("1:", vs[i]), nm)
    if (is.na(i0)) { i0 <- match("0", nm); i1 <- match("1", nm) }
    w <- rep(0, length(cf)); w[c(i0, i1)] <- c(-1, 1)
    dd <- svycontrast(mm, w)
    data.table(variable = vars[[vs[i]]], var = vs[i], no_ai = cf[[i0]], se_no_ai = se[i0],
               ai = cf[[i1]], se_ai = se[i1], p_diff = as.numeric(2 * pnorm(-abs(coef(dd) / SE(dd)))))
  }))
}))
desc <- desc[match(names(vars), var)]
fwrite(desc, file.path(TAB, "08_descriptivos.csv"))
dig <- function(v, x) if (v %in% c("rend_r", "altitud", "hato", "vacas")) fmt(x, 0) else fmt(x, 3)
tx <- desc[, .(Variable = variable,
               `No AI` = mapply(function(v, a, b) paste0(dig(v, a), "|||(", dig(v, b), ")"), var, no_ai, se_no_ai),
               `AI` = mapply(function(v, a, b) paste0(dig(v, a), "|||(", dig(v, b), ")"), var, ai, se_ai),
               `p-value` = fmt(p_diff, 3))]
escribir_tex(tx, file.path(TAB, "08_descriptivos.tex"),
             caption = "Producer characteristics by adoption of artificial insemination, ENA 2022--2025",
             label = "tab:descriptives",
             notas = paste0("Design-based means (standard errors in parentheses) using strata, PSU and expansion factor of each round; natural persons only. ",
                            "Yield trimmed at the 1st and 99th percentiles within round. p-value of the design-based test of equal means. n = ",
                            format(nrow(s), big.mark = ","), " producers."))
print(desc)
guardar_sesion("08_base_analitica")
