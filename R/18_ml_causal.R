# =============================================================================
# 18_ml_causal.R  Aprendizaje automático causal (bosques causales, grf)
# -----------------------------------------------------------------------------
# Qué hace : (a) causal_forest para la IA y para "alguna técnica" sobre el log
#                del rendimiento; efecto promedio (ATE) y en tratados (ATT) por
#                AIPW con las predicciones fuera de bolsa del bosque;
#            (b) heterogeneidad: importancia de variables, CATE promedio por
#                altitud, tamaño del hato, forraje, región natural y Puno,
#                test_calibration y best_linear_projection;
#            (c) curva de maduración: un bosque por tramo de años con IA
#                contra no adoptantes (ATT); el multi-brazo se dejó como
#                diagnóstico porque sus propensiones llegan a 0;
#            (d) validación: superposición de propensiones, calibración y
#                sensibilidad por ronda (un bosque por ronda).
#            Pesos de la encuesta en sample.weights y UPM dentro de ronda en
#            clusters, para que la inferencia respete el muestreo por
#            conglomerados. Semilla fija y num.threads = 4.
# Lee      : data/processed/base_analitica.csv, results/tables/09_*, 10_*
# Escribe  : results/tables/18_ml_ate.csv/.tex, 18_ml_importancia.csv,
#            18_ml_grupos.csv/.tex, 18_ml_calibracion.csv, 18_ml_blp.csv/.tex,
#            18_ml_tramos.csv, 18_ml_por_ronda.csv, 18_ml_comparacion.csv/.tex,
#            18_ml_propensiones.csv (para la figura de superposición)
# Tarda    : unos 15 minutos
# =============================================================================

source("R/00_setup.R")
suppressMessages(library(grf))
HILOS <- 4L
ARBOLES <- 2000L

b <- leer_base()
m <- b[en_muestra & anio >= 2022 & !is.na(gen_ia)]
m <- m[complete.cases(m[, c("ly", "gen_ia", "gen_repr", "gen_any", CTRL_22, "altitud", "region"), with = FALSE])]
m[, `:=`(costa = as.integer(region == "Coast"), selva = as.integer(region == "Amazon"),
         l_exper = log1p(fcoalesce(as.numeric(exper), 0)), l_sup = log1p(fcoalesce(as.numeric(sup_ha), 0)),
         pasto_cult = fcoalesce(as.numeric(pasto_cult), 0), cl = as.integer(factor(upm_anio)))]
# Covariables del bosque: las del modelo econométrico, más territorio y ronda.
# El distrito no entra (más de mil niveles): lo reemplazan altitud, región,
# departamento (código numérico, el bosque lo parte como ordinal) y Puno.
XV <- c(CTRL_22, "altitud", "costa", "selva", "puno", "depto_num", "anio", "l_exper", "l_sup", "pasto_cult")
# Teledetección por distrito y ronda (NDVI seco y heladas), si se extrajo
if ("ndvi_seco" %in% names(m) && mean(!is.na(m$ndvi_seco)) > 0.95) {
  m <- m[!is.na(ndvi_seco) & !is.na(heladas)]
  XV <- c(XV, "ndvi_seco", "heladas")
}
m[, depto_num := as.integer(depto_cod)]
cat("n =", nrow(m), "\n")

bosque <- function(dt, W, xv, semilla = SEMILLA) {
  causal_forest(as.matrix(dt[, ..xv]), dt$ly, dt[[W]], sample.weights = dt$factor,
                clusters = dt$cl, num.trees = ARBOLES, num.threads = HILOS, seed = semilla)
}
ate_tab <- function(cf, etq) {
  rbindlist(lapply(c("all", "treated"), function(ts) {
    a <- average_treatment_effect(cf, target.sample = ts, method = "AIPW")
    data.table(modelo = etq, objetivo = c(all = "ATE", treated = "ATT")[[ts]], b = a[["estimate"]], ee = a[["std.err"]])
  }))
}

# (a) IA (controlando reproductores mejorados) y alguna técnica
cf_ia <- bosque(m, "gen_ia", c("gen_repr", XV))
cf_any <- bosque(m, "gen_any", XV)
ate <- rbind(ate_tab(cf_ia, "Causal forest, AI"), ate_tab(cf_any, "Causal forest, any technique"))
ate[, `:=`(p = 2 * pnorm(-abs(b / ee)), efecto_pct = 100 * (exp(b) - 1),
           ic_inf_pct = 100 * (exp(b - 1.96 * ee) - 1), ic_sup_pct = 100 * (exp(b + 1.96 * ee) - 1), n = nrow(m))]
fwrite(ate, file.path(TAB, "18_ml_ate.csv"))
print(ate)

# (b) Heterogeneidad
vi <- data.table(variable = c("gen_repr", XV), importancia = as.numeric(variable_importance(cf_ia)))[order(-importancia)]
fwrite(vi, file.path(TAB, "18_ml_importancia.csv"))
print(head(vi, 10))

cal <- rbind(cbind(modelo = "AI", as.data.table(test_calibration(cf_ia)[, 1:4], keep.rownames = "termino")),
             cbind(modelo = "Any technique", as.data.table(test_calibration(cf_any)[, 1:4], keep.rownames = "termino")))
setnames(cal, 3:6, c("b", "ee", "t", "p"))
fwrite(cal, file.path(TAB, "18_ml_calibracion.csv"))
print(cal)

blp_vars <- c("altitud", "l_hato", "forraje", "balanceado", "costa", "selva", "puno", intersect(c("ndvi_seco", "heladas"), XV))
Xb <- as.matrix(m[, ..blp_vars]); Xb[, "altitud"] <- Xb[, "altitud"] / 1000   # por cada 1 000 m
blp <- rbind(cbind(modelo = "AI", as.data.table(best_linear_projection(cf_ia, Xb)[, 1:4], keep.rownames = "termino")),
             cbind(modelo = "Any technique", as.data.table(best_linear_projection(cf_any, Xb)[, 1:4], keep.rownames = "termino")))
setnames(blp, 3:6, c("b", "ee", "t", "p"))
fwrite(blp, file.path(TAB, "18_ml_blp.csv"))
print(blp)

grupos <- list(
  Altitude = m[, as.character(alt_banda)],
  `Herd size` = m[, fifelse(hato <= 3, "1-3 head", fifelse(hato <= 10, "4-10 head", ">10 head"))],
  `Stored forage` = m[, fifelse(forraje == 1, "Stores forage", "No stored forage")],
  `Natural region` = m$region,
  Puno = m[, fifelse(puno == 1, "Puno", "Rest of Peru")])
gr <- rbindlist(lapply(names(grupos), function(g) {
  rbindlist(lapply(sort(unique(grupos[[g]])), function(k) {
    s <- grupos[[g]] == k
    rbindlist(lapply(list(AI = cf_ia, `Any technique` = cf_any), function(cf) {
      a <- tryCatch(average_treatment_effect(cf, target.sample = "all", subset = s), error = function(e) c(estimate = NA, std.err = NA))
      data.table(b = a[["estimate"]], ee = a[["std.err"]])
    }), idcol = "tecnica")[, `:=`(dimension = g, grupo = k, n = sum(s), adoptantes_ia = sum(m$gen_ia[s]))]
  }))
}))
gr[, `:=`(p = 2 * pnorm(-abs(b / ee)), efecto_pct = 100 * (exp(b) - 1),
          ic_inf_pct = 100 * (exp(b - 1.96 * ee) - 1), ic_sup_pct = 100 * (exp(b + 1.96 * ee) - 1))]
fwrite(gr, file.path(TAB, "18_ml_grupos.csv"))
print(gr[, .(tecnica, dimension, grupo, b = round(b, 3), ee = round(ee, 3), pct = round(efecto_pct, 1), n)])

# (c) Maduración. Primero se probó multi_arm_causal_forest con los cinco
# brazos (none, 0-2, 3-5, 6-10, 11+): las propensiones de cada tramo llegan a
# 0 en buena parte de la muestra (hay 525 adoptantes recientes entre 28 mil) y
# el AIPW del tramo 0-2 sale infinito. Por eso se estima un bosque binario por
# tramo contra los no adoptantes y se reporta el efecto en los tratados (ATT),
# que solo exige propensiones lejos de 1, no de 0. El multi-brazo queda en
# 18_ml_tramos_multibrazo.csv como diagnóstico.
mt <- m[!is.na(ia_tramo)]
mt[, W := droplevels(factor(ia_tramo, levels = c("none", "0-2", "3-5", "6-10", "11+")))]
mcf <- multi_arm_causal_forest(as.matrix(mt[, c("gen_repr", XV), with = FALSE]), mt$ly, mt$W,
                               sample.weights = mt$factor, clusters = mt$cl, num.trees = ARBOLES,
                               num.threads = HILOS, seed = SEMILLA)
at <- suppressWarnings(average_treatment_effect(mcf, method = "AIPW"))
fwrite(data.table(contraste = as.character(at$contrast), b = at$estimate, ee = at$std.err,
                  min_propension = sapply(levels(mt$W)[-1], function(k) min(mcf$W.hat[, k]))),
       file.path(TAB, "18_ml_tramos_multibrazo.csv"))
tram <- rbindlist(lapply(c("0-2", "3-5", "6-10", "11+"), function(k) {
  d <- mt[W %in% c("none", k)][, Wk := as.integer(W == k)]
  cf <- bosque(d, "Wk", c("gen_repr", XV))
  a <- average_treatment_effect(cf, target.sample = "treated", method = "AIPW")
  data.table(tramo = k, b = a[["estimate"]], ee = a[["std.err"]], n_tramo = sum(d$Wk), n = nrow(d),
             e_min_tratados = min(cf$W.hat[d$Wk == 1]), e_max_tratados = max(cf$W.hat[d$Wk == 1]))
}))
tram[, `:=`(p = 2 * pnorm(-abs(b / ee)), efecto_pct = 100 * (exp(b) - 1),
            ic_inf_pct = 100 * (exp(b - 1.96 * ee) - 1), ic_sup_pct = 100 * (exp(b + 1.96 * ee) - 1))]
fwrite(tram, file.path(TAB, "18_ml_tramos.csv"))
print(tram)

# (d) Validación: propensiones para la figura de superposición y bosques por ronda
fwrite(data.table(tecnica = rep(c("AI", "Any technique"), each = nrow(m)),
                  W = c(m$gen_ia, m$gen_any), e_hat = c(cf_ia$W.hat, cf_any$W.hat)),
       file.path(TAB, "18_ml_propensiones.csv"))
pr <- rbindlist(lapply(2022:2025, function(y) {
  d <- m[anio == y]
  cf <- bosque(d, "gen_ia", c("gen_repr", setdiff(XV, "anio")))
  ate_tab(cf, paste("AI, round", y))[, `:=`(n = nrow(d), adoptantes = sum(d$gen_ia))]
}))
pr[, `:=`(p = 2 * pnorm(-abs(b / ee)), efecto_pct = 100 * (exp(b) - 1))]
fwrite(pr, file.path(TAB, "18_ml_por_ronda.csv"))
print(pr)

# -----------------------------------------------------------------------------
# Comparación con la econometría (09_ y 10_)
# -----------------------------------------------------------------------------
d9 <- fread(file.path(TAB, "09_diferencial.csv")); ai <- fread(file.path(TAB, "10_aipw.csv"))
t10 <- fread(file.path(TAB, "10_tramos.csv")); gp <- fread(file.path(TAB, "10_gps_tramos.csv"))
cmp <- rbind(
  d9[termino == "gen_ia" & modelo %in% c("(1) AI & sires, FE", "(2) AI & sires, FE weighted", "(3) AI & sires, survey design, dept FE"),
     .(enfoque = "Econometric", estimador = modelo, objetivo = "AI, conditional", b, ee)],
  ai[, .(enfoque = "Econometric", estimador = toupper(sub("_", " ", estimador)), objetivo = paste("AI,", toupper(sub(".*_", "", estimador))), b, ee)],
  ate[modelo == "Causal forest, AI", .(enfoque = "Causal ML", estimador = "Causal forest (AIPW)", objetivo = paste("AI,", objetivo), b, ee)],
  d9[termino == "gen_any" & modelo %in% c("(4) Any technique, FE", "(5) Any technique, FE weighted"),
     .(enfoque = "Econometric", estimador = modelo, objetivo = "Any technique, conditional", b, ee)],
  ate[modelo == "Causal forest, any technique", .(enfoque = "Causal ML", estimador = "Causal forest (AIPW)", objetivo = paste("Any technique,", objetivo), b, ee)],
  t10[modelo == "AI, FE weighted", .(enfoque = "Econometric", estimador = "FE weighted, years bins", objetivo = paste("AI", tramo, "years"), b, ee)],
  gp[, .(enfoque = "Econometric", estimador = "GPS-IPW + RA", objetivo = paste("AI", tramo, "years"), b, ee)],
  tram[, .(enfoque = "Causal ML", estimador = "Causal forest per bin (ATT)", objetivo = paste("AI", tramo, "years"), b, ee)])
cmp[, `:=`(efecto_pct = 100 * (exp(b) - 1), ic_inf_pct = 100 * (exp(b - 1.96 * ee) - 1), ic_sup_pct = 100 * (exp(b + 1.96 * ee) - 1))]
fwrite(cmp, file.path(TAB, "18_ml_comparacion.csv"))
escribir_tex(cmp[, .(Target = objetivo, Approach = enfoque, Estimator = estimador, `Log points` = celda(b, ee, NA),
                     `Effect (%)` = fmt(efecto_pct, 1), `95% CI (%)` = paste0("[", fmt(ic_inf_pct, 1), ", ", fmt(ic_sup_pct, 1), "]"))],
             file.path(TAB, "18_ml_comparacion.tex"),
             caption = "Econometric and causal machine-learning estimates of the yield differential, ENA 2022--2025",
             label = "tab:mlcomparison",
             notas = paste0("Dependent variable: log litres per cow per year. Causal forests (grf, ", ARBOLES, " trees) with survey weights and PSU clusters; doubly robust (AIPW) averages of out-of-bag scores. ",
                            "Econometric rows from Tables \\ref{tab:differential}, \\ref{tab:aipw} and \\ref{tab:maturation}. n = ", format(nrow(m), big.mark = ","), "."),
             alinear = "lllrrr", tamano = "\\footnotesize", sep_col = "4pt")
gr[, cel := celda(b, ee, p)]
gt <- dcast(gr, dimension + grupo + n ~ tecnica, value.var = "cel")
escribir_tex(gt[, .(Dimension = dimension, Group = grupo, N = format(n, big.mark = ","), AI, `Any technique`)],
             file.path(TAB, "18_ml_grupos.tex"),
             caption = "Average conditional effects by subgroup from causal forests, ENA 2022--2025 (log points)",
             label = "tab:ml-groups",
             notas = "Doubly robust averages of causal-forest scores within each subgroup; survey weights and PSU clusters.",
             alinear = "llrrr")
blp[, cel := celda(b, ee, p)]
bt <- dcast(blp, termino ~ modelo, value.var = "cel")
escribir_tex(bt[, .(Term = termino, AI, `Any technique`)], file.path(TAB, "18_ml_blp.tex"),
             caption = "Best linear projection of the conditional effect on producer and territorial characteristics (log points)",
             label = "tab:ml-blp",
             notas = "best\\_linear\\_projection (grf) with doubly robust scores; altitude in thousands of metres; region reference: Highlands.",
             alinear = "lrr")
guardar_sesion("18_ml_causal")
