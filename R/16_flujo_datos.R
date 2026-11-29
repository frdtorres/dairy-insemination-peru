# =============================================================================
# 16_flujo_datos.R  Flujo de datos: cuántos registros quedan en cada paso
# -----------------------------------------------------------------------------
# Qué hace : documenta, ronda por ronda, el camino desde el archivo del INEI
#            hasta la muestra de cada modelo: filas del capítulo 400B, leche
#            de vaca, unión con el 500AB y los demás capítulos, personas
#            naturales con diseño, rendimiento declarado, recorte 1-99, pregunta
#            genética disponible y controles completos. La revista (Information
#            Processing in Agriculture) lo pide como figura de flujo.
# Lee      : data/raw/ENA/<año>/*400B*, data/processed/base_analitica.csv,
#            results/tables/03_union.csv
# Escribe  : results/tables/flujo_datos.csv (largo) y flujo_datos.tex (ancho)
# Tarda    : alrededor de 1 minuto
# =============================================================================

source("R/00_setup.R")

b <- leer_base()
filas400b <- rbindlist(lapply(RONDAS, function(y) {
  f <- buscar_cap(y, "400b\\.(dta|sav|csv)$")
  data.table(anio = y, n = nrow(leer(f)), archivo = basename(f))
}))
union <- fread(file.path(TAB, "03_union.csv"))

cc <- function(dt, vs) dt[complete.cases(dt[, vs, with = FALSE])]
pasos <- list(
  list("01", "Rows in chapter 400B (all livestock by-products)", filas400b[, .(anio, n)]),
  list("02", "Cow-milk producers (P411B = 1), one row per farm", b[, .N, by = anio]),
  list("03", "Linked to chapter 500AB (practices)", union[, .(anio, N = unidos)]),
  list("04", "Natural persons with complete design (strata, PSU, weight)", b[en_diseno == TRUE, .N, by = anio]),
  list("05", "With milk output and cows milked (yield defined)", b[en_diseno == TRUE & !is.na(rend), .N, by = anio]),
  list("06", "Yield within 1st-99th percentile of the round", b[en_muestra == TRUE, .N, by = anio]),
  list("07", "Genetic-improvement question asked (not 2014, 2021)", b[en_muestra == TRUE & !is.na(gen_any), .N, by = anio]),
  list("08", "Complete controls, 2015-2019 model (single genetic question)",
       cc(b[en_muestra == TRUE & anio %in% 2015:2019], c("ly", "gen_any", CTRL_15))[, .N, by = anio]),
  list("09", "Complete controls, 2022-2025 models (AI, sires, embryos)",
       cc(b[en_muestra == TRUE & anio >= 2022 & !is.na(gen_ia)], c("ly", "gen_ia", "gen_repr", CTRL_22))[, .N, by = anio]),
  list("10", "of which AI adopters with years since adoption",
       cc(b[en_muestra == TRUE & anio >= 2022 & gen_ia %in% 1 & !is.na(ia_anios)], c("ly", "gen_repr", CTRL_22))[, .N, by = anio]),
  list("11", "Altitude measured at the sample point (INEI 2014-18, SRTM 2023-25)",
       b[en_muestra == TRUE & alt_fuente %in% c("INEI punto", "SRTM punto"), .N, by = anio]),
  list("12", "With farm-gate milk price (sellers)", b[en_muestra == TRUE & !is.na(precio_lt), .N, by = anio])
)
flujo <- rbindlist(lapply(pasos, function(p) {
  x <- copy(p[[3]]); setnames(x, 2, "registros")
  x[, `:=`(paso = p[[1]], descripcion = p[[2]])]
  x[]
}))
flujo <- merge(CJ(paso = unique(flujo$paso), anio = RONDAS), flujo, by = c("paso", "anio"), all.x = TRUE)
flujo[, descripcion := descripcion[!is.na(descripcion)][1], by = paso]
flujo[is.na(registros), registros := 0L]
setcolorder(flujo, c("paso", "descripcion", "anio", "registros"))
fwrite(flujo, file.path(TAB, "flujo_datos.csv"))

an <- dcast(flujo, paso + descripcion ~ anio, value.var = "registros")
an[, Total := rowSums(.SD), .SDcols = as.character(RONDAS)]
tx <- an[, c(list(Step = paste0(as.integer(paso), ". ", descripcion)),
             lapply(.SD, function(x) format(x, big.mark = ","))), .SDcols = c(as.character(RONDAS), "Total")]
escribir_tex(tx, file.path(TAB, "flujo_datos.tex"),
             caption = "Data flow from the INEI files to the estimation samples, by survey round (number of records)",
             label = "tab:dataflow",
             notas = "No ENA round was carried out in 2020. Records are farms (agricultural units) except in step 1. Companies (a separate sampling frame without strata) are dropped in step 4. Step 3 uses the key district + PSU + producer + unit.",
             alinear = paste0("p{5.2cm}", strrep("r", length(RONDAS) + 1)))
print(an)
guardar_sesion("16_flujo_datos")
