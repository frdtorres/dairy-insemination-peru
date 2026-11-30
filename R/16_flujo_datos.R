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
# Escribe  : results/tables/flujo_datos.csv (largo) y flujo_datos.tex (ancho),
#            flujo_n_estimadores.csv (por qué n difiere entre estimadores)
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
  # 2014 sí pregunta mejoramiento genético (P501A_16), pero su capítulo 400B no
  # trae producción, así que ningún registro de 2014 llega a este paso; 2021 no
  # pregunta genética (corrección de la etiqueta, revisión de nov. 2026)
  list("07", "Genetic-improvement question answered (2014: asked, but no milk output; 2021: not asked)", b[en_muestra == TRUE & !is.na(gen_any), .N, by = anio]),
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

# -----------------------------------------------------------------------------
# Por qué n difiere un poco entre estimadores (28 370 / 28 229 / 28 334 /
# 28 333; adoptantes 3 725 / 3 722 / 3 724 / 3 507). Se cuenta, no se supone.
# -----------------------------------------------------------------------------
m9 <- cc(b[en_muestra == TRUE & anio >= 2022 & !is.na(gen_ia)], c("ly", "gen_ia", "gen_repr", CTRL_22))
singl <- function(dt, g) dt[, .N, by = g][N == 1, sum(N)]
ai9 <- m9[gen_ia == 1 & !is.na(ia_antiguo)]
sin_alt <- m9[is.na(alt_banda) | is.na(region)]
sin_clima <- m9[!is.na(alt_banda) & !is.na(region) & !is.na(altitud) & (is.na(ndvi_seco) | is.na(heladas))]
# Singletons de ronda 1: un distrito con un solo productor; fixest los quita
# porque su efecto fijo los ajusta exactamente
ai_d <- copy(ai9); repeat { s1 <- ai_d[, .N, by = ubigeo][N == 1, ubigeo]; if (!length(s1)) break; ai_d <- ai_d[!ubigeo %in% s1] }
nest <- data.table(
  muestra = c("Step 9: complete controls (svyglm, survey design)", "FE regressions (district + year): singletons dropped",
              "AIPW / IPWRA / GPS: drop farms without altitude band", "Causal forest: also drop farms without NDVI or frost data",
              "Step 10: AI adopters with years since adoption", "AI adopters in the AIPW sample (altitude available)",
              "Old vs recent, department FE: singleton department dropped", "Old vs recent, district FE: singleton districts dropped"),
  n = c(nrow(m9), nrow(m9) - singl(m9, "ubigeo"), nrow(m9) - nrow(sin_alt), nrow(m9) - nrow(sin_alt) - nrow(sin_clima),
        nrow(ai9), m9[!is.na(alt_banda) & !is.na(region), sum(gen_ia)], nrow(ai9) - singl(ai9, "depto_cod"), nrow(ai_d)),
  quitados = c(0L, singl(m9, "ubigeo"), nrow(sin_alt), nrow(sin_alt) + nrow(sin_clima), NA, nrow(ai9) - m9[!is.na(alt_banda) & !is.na(region), sum(gen_ia)],
               singl(ai9, "depto_cod"), nrow(ai9) - nrow(ai_d)))
fwrite(nest, file.path(TAB, "flujo_n_estimadores.csv"))
print(nest)
nota_n <- sprintf(paste("Estimation samples differ slightly: %s farms with complete controls (survey-design model); %s after fixest drops %s district singletons (FE models);",
                        "%s in the propensity-score estimators (%s farms lack altitude); %s in the causal forests (one more lacks NDVI and frost data).",
                        "AI adopters: %s with years since adoption; %s with altitude; %s in the old-versus-recent model with department FE (one singleton department)."),
                  format(nest$n[1], big.mark = ","), format(nest$n[2], big.mark = ","), nest$quitados[2], format(nest$n[3], big.mark = ","), nest$quitados[3],
                  format(nest$n[4], big.mark = ","), format(nest$n[5], big.mark = ","), format(nest$n[6], big.mark = ","), format(nest$n[7], big.mark = ","))

an <- dcast(flujo, paso + descripcion ~ anio, value.var = "registros")
an[, Total := rowSums(.SD), .SDcols = as.character(RONDAS)]
tx <- an[, c(list(Step = paste0(as.integer(paso), ". ", descripcion)),
             lapply(.SD, function(x) format(x, big.mark = ","))), .SDcols = c(as.character(RONDAS), "Total")]
escribir_tex(tx, file.path(TAB, "flujo_datos.tex"),
             caption = "Data flow from the INEI files to the estimation samples, by survey round (number of records)",
             label = "tab:dataflow",
             notas = paste("No ENA round was carried out in 2020. Records are farm-round records (agricultural units in each round) except in step 1. Companies (a separate sampling frame without strata) are dropped in step 4. Step 3 uses the key district + PSU + producer + unit.",
                           "The 2014 round asked the genetic-improvement question but chapter 400B recorded no milk output, so no 2014 farm reaches step 5.", nota_n),
             alinear = paste0("p{5.2cm}", strrep("r", length(RONDAS) + 1)))
print(an)
guardar_sesion("16_flujo_datos")
