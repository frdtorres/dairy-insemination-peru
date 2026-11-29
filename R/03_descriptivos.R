# =============================================================================
# 03_descriptivos.R  Unión 400B-500AB, diseño muestral y descriptivos básicos
# -----------------------------------------------------------------------------
# Qué hace : une leche con prácticas, declara el diseño de cada ronda y estima
#            rendimiento, adopción y rendimiento por tramo de años con IA.
#            Es la primera versión del análisis: el recorte 1-99 es sobre todas
#            las rondas juntas y así se deja para no cambiar cifras ya citadas.
#            El análisis del paper (08_ en adelante) recorta por ronda.
# Lee      : data/processed/leche_productor.csv, practicas_productor.csv
# Escribe  : data/processed/leche_practicas.csv
#            results/tables/03_union.csv              tasa de union por ronda
#            results/tables/03_rendimiento.csv        rendimiento con diseño, por ronda
#            results/tables/03_adopcion_leche.csv     adopcion entre productores de leche
#            results/tables/03_rend_por_ia.csv        rendimiento segun inseminacion artificial
#            results/tables/03_rend_por_anios_ia.csv  rendimiento segun años desde la adopcion
# Tarda    : unos 30 segundos
# =============================================================================

source("R/00_setup.R")
suppressMessages(library(survey))
options(survey.lonely.psu = "adjust")

leche <- fread(file.path(OUT, "leche_productor.csv"), na.strings = c("NA",""), colClasses = list(character = c("ubigeo","estrato","upm","id_prod","ua","id_ua")))
prac  <- fread(file.path(OUT, "practicas_productor.csv"), colClasses = list(character = c("ubigeo","upm","id_prod","ua","id_ua")))

pcols <- setdiff(names(prac), c("ubigeo","upm","id_prod","ua","factor"))
d <- merge(leche, prac[, ..pcols], by = c("anio","id_ua"), all.x = TRUE)

union <- d[, .(leche = .N,
               unidos = sum(!is.na(gen_alguna) | !is.na(forraje) | !is.na(rotacion)),
               tasa = round(mean(!is.na(gen_alguna) | !is.na(forraje) | !is.na(rotacion)), 3)),
           by = anio][order(anio)]
fwrite(union, file.path(TAB, "03_union.csv"))
cat("\nUnion 400B con 500AB\n"); print(union)

fwrite(d, file.path(OUT, "leche_practicas.csv"))

# El rendimiento tiene colas absurdas por errores de captura; se acota al 1 y 99
lim <- d[!is.na(rend), quantile(rend, c(0.01, 0.99), na.rm = TRUE)]
d[, rend_rec := fifelse(rend >= lim[1] & rend <= lim[2], rend, NA_real_)]

# Diseño por ronda: el estrato y la UPM cambian de nombre, ya armonizados en 01
# Solo la muestra de personas naturales entra al diseño: las empresas (CODIGO 2)
# son otro marco y el INEI no les publica estrato en ninguna ronda.
diseno <- function(dt) {
  dt <- dt[!is.na(factor) & factor > 0 & !is.na(estrato) & estrato != ""]
  svydesign(ids = ~upm, strata = ~estrato, weights = ~factor, data = dt, nest = TRUE)
}

rend_tab <- rbindlist(lapply(sort(unique(d$anio)), function(y) {
  dt <- d[anio == y & !is.na(rend_rec)]
  if (nrow(dt) < 50) return(NULL)
  ds <- diseno(dt)
  m  <- svymean(~rend_rec, ds, na.rm = TRUE)
  q  <- svyquantile(~rend_rec, ds, quantiles = c(0.25, 0.5, 0.75), na.rm = TRUE, ci = FALSE)
  data.table(anio = y, n = nrow(dt),
             media = round(coef(m)), ee = round(SE(m), 1),
             p25 = round(as.numeric(q[[1]])[1]),
             p50 = round(as.numeric(q[[1]])[2]),
             p75 = round(as.numeric(q[[1]])[3]))
}), fill = TRUE)
fwrite(rend_tab, file.path(TAB, "03_rendimiento.csv"))
cat("\nRendimiento litros/vaca/año, estimado con diseño (recortado 1-99)\n"); print(rend_tab)

# Adopcion entre los productores de leche, con diseño
adop <- rbindlist(lapply(sort(unique(d$anio)), function(y) {
  dt <- d[anio == y]
  vs <- c("gen_alguna","gen_ia","gen_repr","gen_emb","forraje","balanceado","ordeno","registros","rotacion")
  vs <- vs[sapply(vs, function(v) sum(!is.na(dt[[v]])) > 50)]
  if (!length(vs)) return(NULL)
  ds <- diseno(dt)
  m <- svymean(reformulate(vs), ds, na.rm = TRUE)
  data.table(anio = y, variable = vs, prop = round(as.numeric(coef(m)), 4),
             ee = round(as.numeric(SE(m)), 4))
}), fill = TRUE)
fwrite(adop, file.path(TAB, "03_adopcion_leche.csv"))
cat("\nAdopcion entre productores de leche (proporcion ponderada)\n")
print(dcast(adop, anio ~ variable, value.var = "prop"))

# Rendimiento segun inseminacion artificial, 2022-2025
ia <- rbindlist(lapply(2022:2025, function(y) {
  dt <- d[anio == y & !is.na(rend_rec) & !is.na(gen_ia)]
  if (nrow(dt) < 100) return(NULL)
  ds <- diseno(dt)
  m <- svyby(~rend_rec, ~gen_ia, ds, svymean, na.rm = TRUE)
  data.table(anio = y, ia = m$gen_ia, media = round(m$rend_rec), ee = round(m$se, 1),
             n = dt[, .N, by = gen_ia][order(gen_ia)]$N)
}), fill = TRUE)
fwrite(ia, file.path(TAB, "03_rend_por_ia.csv"))
cat("\nRendimiento segun inseminacion artificial\n"); print(ia)

# Dosis: años desde la adopcion de la inseminacion artificial
d[, ia_tramo := cut(ia_anios, breaks = c(-1, 0, 2, 5, 10, 100),
                    labels = c("sin IA", "1-2", "3-5", "6-10", "11+"))]
d[gen_ia == 0, ia_tramo := "sin IA"]
dose <- rbindlist(lapply(2022:2025, function(y) {
  dt <- d[anio == y & !is.na(rend_rec) & !is.na(ia_tramo)]
  if (nrow(dt) < 100) return(NULL)
  ds <- diseno(dt)
  m <- svyby(~rend_rec, ~ia_tramo, ds, svymean, na.rm = TRUE)
  data.table(anio = y, tramo = as.character(m$ia_tramo), media = round(m$rend_rec), ee = round(m$se, 1))
}), fill = TRUE)
fwrite(dose, file.path(TAB, "03_rend_por_anios_ia.csv"))
cat("\nRendimiento por años desde la adopcion de la IA\n")
print(dcast(dose, tramo ~ anio, value.var = "media"))
