# =============================================================================
# 25_revision.R  Análisis nuevos pedidos por la revisión independiente
# -----------------------------------------------------------------------------
# Qué hace : responde a los puntos 1-4 y 8 de la revisión sobre el diferencial
#            de rendimiento asociado a la inseminación artificial (IA):
#            (1) confusión territorial: AIPW/IPWRA, puntaje de propensión por
#                tramo y bosque causal controlando por DISTRITO (antes solo
#                departamento). Propensión logit con efectos fijos de distrito
#                y ronda (fixest::feglm) y modelos de resultado por brazo con
#                efectos fijos de distrito y ronda (fixest::feols), en los
#                distritos donde hay adoptantes y no adoptantes. El bosque
#                recibe Y.hat y W.hat de esos modelos, con ajuste cruzado en
#                5 particiones por UPM-ronda (ortogonalización de Robinson).
#                Ver docs/DECISIONES_ROBUSTEZ.md;
#            (2) solo controles previos a la adopción (tamaño del hato,
#                territorio, ronda y años en la actividad) frente a la
#                especificación completa, que incluye posibles mediadores;
#            (3) superposición: ATE y ATT recortando la propensión a
#                [0,05; 0,95] (Crump et al., 2009) y porcentaje recortado;
#            (4) amontonamiento de los años declarados en 5, 10, 15 y 20:
#                distribución, tramos alternativos (0-3, 4-7, 8-12, 13+) y
#                versiones que excluyen los valores amontonados;
#            (8) error estándar: si las UPM se repiten entre rondas, y
#                agrupación por UPM-ronda, UPM y distrito;
#            y arma la tabla resumen tab:robust-new con todas las variantes
#            del diferencial principal de la IA.
# Lee      : data/processed/base_analitica.csv, results/tables/09_diferencial.csv,
#            10_aipw.csv, 18_ml_ate.csv
# Escribe  : results/tables/25_geo_distrito.csv/.tex, 25_gps_tramos_distrito.csv/.tex,
#            25_preadopcion.csv/.tex, 25_superposicion_recorte.csv, 25_superposicion.tex,
#            25_anios_distribucion.csv/.tex, 25_amontonamiento.csv/.tex,
#            25_errores_estandar.csv/.tex, 25_upm_repetidas.csv,
#            25_resumen_robustez.csv/.tex (tab:robust-new)
# Tarda    : unos 20 minutos (bootstrap B = 200 y tres bosques)
# Correr   : OMP_NUM_THREADS=1 Rscript R/25_revision.R   (desde la raíz)
# =============================================================================

source("R/00_setup.R")
suppressMessages({library(fixest); library(grf)})
setFixest_nthreads(1)   # el paralelismo lo usa el bootstrap (4 núcleos)
setFixest_notes(FALSE)
# B y el número de árboles se pueden bajar para una prueba rápida
B <- as.integer(Sys.getenv("B_REVISION", "200"))
HILOS <- 4L
ARBOLES <- as.integer(Sys.getenv("ARBOLES_REVISION", "2000"))
set.seed(SEMILLA)

b <- leer_base()
m <- b[en_muestra & anio >= 2022 & !is.na(gen_ia)]
m <- m[complete.cases(m[, c("ly", "gen_ia", "gen_repr", CTRL_22), with = FALSE])]
m[, l_exper := log1p(exper)]
ctrl <- paste(CTRL_22, collapse = " + ")
# Muestra de los estimadores con puntaje (igual que 10_): falta altitud en 36
mc <- m[!is.na(alt_banda) & !is.na(region)]
cat("n completa:", nrow(m), " n con altitud:", nrow(mc), "\n")

pct <- function(x) 100 * (exp(x) - 1)
completar <- function(dt) {
  dt[, `:=`(p = 2 * pnorm(-abs(b / ee)), efecto_pct = pct(b),
            ic_inf_pct = pct(b - 1.96 * ee), ic_sup_pct = pct(b + 1.96 * ee))]
  dt[]
}
ic_txt <- function(lo, hi) paste0("[", fmt(lo, 1), ", ", fmt(hi, 1), "]")
fe_mod <- function(f, dt, w = TRUE, cl = ~upm_anio) {
  if (w) feols(f, dt, weights = ~factor, cluster = cl) else feols(f, dt, cluster = cl)
}
# Distritos con adoptantes y no adoptantes: solo ahí el efecto fijo de
# distrito deja comparar dentro del distrito
con_variacion <- function(dd, trat) {
  v <- dd[, .(k = uniqueN(get(trat))), by = ubigeo][k == 2, ubigeo]
  dd[ubigeo %in% v]
}

# =============================================================================
# (1) y (3) Estimadores doblemente robustos con departamento y con distrito,
#     con y sin recorte de la propensión a [0,05; 0,95]
# =============================================================================
XF_DEP <- paste("~ gen_repr +", ctrl, "+ factor(depto_cod) + factor(region) + alt_banda + factor(anio)")

# Núcleo común: dado e, mu1, mu0 y pesos, los cuatro estimadores. El IPWRA es
# mínimos cuadrados ponderados del resultado sobre el tratamiento y las
# covariables (con los mismos efectos fijos que el puntaje).
dr_nucleo <- function(y, t, w, e, mu1, mu0) {
  c(aipw_ate = sum(w * (mu1 - mu0 + t * (y - mu1) / e - (1 - t) * (y - mu0) / (1 - e))) / sum(w),
    aipw_att = sum(w * (t * (y - mu0) - (1 - t) * e / (1 - e) * (y - mu0))) / sum(w * t))
}

# Departamento: lo mismo que 10_maduracion.R (logit con dummies)
dr_dep <- function(dd, recorte = NULL) {
  X <- model.matrix(as.formula(XF_DEP), dd)
  y <- dd$ly; t <- dd$gen_ia; w <- dd$factor / mean(dd$factor)
  ps <- suppressWarnings(glm.fit(X, t, weights = w, family = quasibinomial()))
  if (!is.null(recorte)) {
    k <- ps$fitted.values >= recorte & ps$fitted.values <= 1 - recorte
    return(dr_dep(dd[k]))
  }
  e <- pmin(pmax(ps$fitted.values, 0.01), 0.99)
  m1 <- lm.wfit(X[t == 1, , drop = FALSE], y[t == 1], w[t == 1])
  m0 <- lm.wfit(X[t == 0, , drop = FALSE], y[t == 0], w[t == 0])
  b1 <- m1$coefficients; b1[is.na(b1)] <- 0; b0 <- m0$coefficients; b0[is.na(b0)] <- 0
  out <- dr_nucleo(y, t, w, e, drop(X %*% b1), drop(X %*% b0))
  wa <- w * (t + (1 - t) * e / (1 - e)); wb <- w * (t / e + (1 - t) / (1 - e))
  c(out, ipwra_att = unname(lm.wfit(cbind(t, X), y, wa)$coefficients[1]),
    ipwra_ate = unname(lm.wfit(cbind(t, X), y, wb)$coefficients[1]), n = nrow(dd), tratados = sum(t))
}

# Distrito: logit con efectos fijos de distrito y ronda (feglm) y regresión
# por brazo con efectos fijos de distrito y ronda. fixef.rm = "none" en el
# resultado para que todos los distritos tengan su efecto fijo en ambos brazos.
F_PS_D <- as.formula(paste("gen_ia ~ gen_repr +", ctrl, "+ alt_banda | ubigeo + anio"))
F_Y_D <- as.formula(paste("ly ~ gen_repr +", ctrl, "+ alt_banda | ubigeo + anio"))
F_RA_D <- as.formula(paste("ly ~ gen_ia + gen_repr +", ctrl, "+ alt_banda | ubigeo + anio"))
prop_dist <- function(dd) {
  ps <- suppressWarnings(feglm(F_PS_D, dd, family = binomial, weights = ~w, notes = FALSE))
  predict(ps, newdata = dd)
}
dr_dist <- function(dd, recorte = NULL) {
  dd <- con_variacion(copy(dd), "gen_ia")
  dd[, w := factor / mean(factor)]
  e <- prop_dist(dd)
  dd <- dd[!is.na(e)]; e <- e[!is.na(e)]
  if (!is.null(recorte)) {
    k <- e >= recorte & e <= 1 - recorte
    r <- dr_dist(dd[k])
    return(r)
  }
  e <- pmin(pmax(e, 0.01), 0.99)
  m1 <- feols(F_Y_D, dd[gen_ia == 1], weights = ~w, fixef.rm = "none", notes = FALSE)
  m0 <- feols(F_Y_D, dd[gen_ia == 0], weights = ~w, fixef.rm = "none", notes = FALSE)
  mu1 <- predict(m1, newdata = dd); mu0 <- predict(m0, newdata = dd)
  ok <- !is.na(mu1) & !is.na(mu0)
  dd <- dd[ok]; e <- e[ok]; mu1 <- mu1[ok]; mu0 <- mu0[ok]
  y <- dd$ly; t <- dd$gen_ia; w <- dd$w
  out <- dr_nucleo(y, t, w, e, mu1, mu0)
  dd[, wa := w * (gen_ia + (1 - gen_ia) * e / (1 - e))]
  dd[, wb := w * (gen_ia / e + (1 - gen_ia) / (1 - e))]
  c(out, ipwra_att = unname(coef(feols(F_RA_D, dd, weights = ~wa, notes = FALSE))["gen_ia"]),
    ipwra_ate = unname(coef(feols(F_RA_D, dd, weights = ~wb, notes = FALSE))["gen_ia"]),
    n = nrow(dd), tratados = sum(t))
}

variantes <- list(dep = function(dd) dr_dep(dd), dep_rec = function(dd) dr_dep(dd, 0.05),
                  dist = function(dd) dr_dist(dd), dist_rec = function(dd) dr_dist(dd, 0.05))
todas <- function(dd) unlist(lapply(variantes, function(f) f(dd)))
est <- todas(mc)
print(round(est, 4))
t0 <- Sys.time()
bt <- boot_upm(mc, todas, B = B)
cat("bootstrap doblemente robusto:", format(Sys.time() - t0), " réplicas:", nrow(bt), "\n")
nm <- names(est)
geo <- rbindlist(lapply(names(variantes), function(v) {
  ks <- c("aipw_ate", "aipw_att", "ipwra_att", "ipwra_ate")
  data.table(variante = v, estimador = ks, b = est[paste0(v, ".", ks)],
             ee = apply(bt[, paste0(v, ".", ks), drop = FALSE], 2, sd),
             n = est[paste0(v, ".n")], tratados = est[paste0(v, ".tratados")], B = nrow(bt))
}))
geo[, `:=`(control_geo = fifelse(grepl("^dep", variante), "Department", "District"),
           recorte = fifelse(grepl("rec", variante), "[0.05, 0.95]", "none"),
           estimando = toupper(sub(".*_", "", estimador)), metodo = toupper(sub("_.*", "", estimador)))]
completar(geo)
# Porcentaje recortado (sobre la muestra de cada control geográfico)
pdep <- suppressWarnings(glm.fit(model.matrix(as.formula(XF_DEP), mc), mc$gen_ia,
                                 weights = mc$factor / mean(mc$factor), family = quasibinomial()))$fitted.values
mdv <- con_variacion(copy(mc), "gen_ia")[, w := factor / mean(factor)]
pdis <- prop_dist(mdv)
rec_info <- data.table(
  control_geo = c("Department", "District"),
  n_base = c(nrow(mc), sum(!is.na(pdis))),
  pct_bajo_005 = c(100 * mean(pdep < 0.05), 100 * mean(pdis < 0.05, na.rm = TRUE)),
  pct_sobre_095 = c(100 * mean(pdep > 0.95), 100 * mean(pdis > 0.95, na.rm = TRUE)),
  pct_recortado = c(100 * mean(pdep < 0.05 | pdep > 0.95), 100 * mean(pdis < 0.05 | pdis > 0.95, na.rm = TRUE)),
  pct_tratados_recortados = c(100 * mean((pdep < 0.05 | pdep > 0.95)[mc$gen_ia == 1]),
                              100 * mean((pdis < 0.05 | pdis > 0.95)[mdv$gen_ia == 1], na.rm = TRUE)),
  n_fuera_distritos_sin_variacion = c(0L, nrow(mc) - nrow(mdv)),
  tratados_fuera_distritos_sin_variacion = c(0L, sum(mc$gen_ia) - sum(mdv$gen_ia)))
print(rec_info)
print(geo[, .(variante, estimador, b = round(b, 3), ee = round(ee, 3), pct = round(efecto_pct, 1), n, tratados)])

# =============================================================================
# (1) Puntaje de propensión por tramo de años (IPWRA, ATT), departamento y
#     distrito. El multinomial de 10_ no admite 1 500 efectos fijos de
#     distrito; se estima un logit binario por tramo contra los no adoptantes
#     (como el bosque por tramo de 18_) y se repite con departamento para
#     separar el cambio de método del cambio de control geográfico.
# =============================================================================
TRAMOS <- c("0-2", "3-5", "6-10", "11+")
tramo_att <- function(dd, k, geo_fe, var = "ia_tramo") {
  s <- copy(dd[get(var) %in% c("none", k)])
  s[, Wk := as.integer(get(var) == k)]
  if (geo_fe == "ubigeo") s <- con_variacion(s, "Wk")
  s[, w := factor / mean(factor)]
  fps <- as.formula(paste("Wk ~ gen_repr +", ctrl, "+ alt_banda + region |", geo_fe, "+ anio"))
  ps <- suppressWarnings(feglm(fps, s, family = binomial, weights = ~w, notes = FALSE))
  e <- predict(ps, newdata = s)
  s <- s[!is.na(e)]; e <- pmin(pmax(e[!is.na(e)], 0.01), 0.99)
  s[, wa := w * (Wk + (1 - Wk) * e / (1 - e))]
  fy <- as.formula(paste("ly ~ Wk + gen_repr +", ctrl, "+ alt_banda + region |", geo_fe, "+ anio"))
  c(b = unname(coef(feols(fy, s, weights = ~wa, notes = FALSE))["Wk"]), n = nrow(s), n_tramo = sum(s$Wk))
}
mg <- mc[!is.na(ia_tramo)]
tramos_todos <- function(dd) {
  unlist(lapply(c(depto_cod = "depto_cod", ubigeo = "ubigeo"), function(g)
    sapply(TRAMOS, function(k) tramo_att(dd, k, g)["b"])))
}
g_est <- tramos_todos(mg)
g_n <- rbindlist(lapply(c("depto_cod", "ubigeo"), function(g) rbindlist(lapply(TRAMOS, function(k) {
  r <- tramo_att(mg, k, g); data.table(geo = g, tramo = k, n = r[["n"]], n_tramo = r[["n_tramo"]]) }))))
t0 <- Sys.time()
g_bt <- boot_upm(mg, tramos_todos, B = B)
cat("bootstrap tramos:", format(Sys.time() - t0), "\n")
gps_d <- data.table(clave = names(g_est), b = g_est, ee = apply(g_bt, 2, sd), B = nrow(g_bt))
gps_d[, geo := sub("\\..*", "", clave)]
gps_d[, tramo := rep(TRAMOS, 2)]
gps_d <- merge(gps_d, g_n, by = c("geo", "tramo"))
gps_d[, control_geo := fifelse(geo == "ubigeo", "District", "Department")]
completar(gps_d)
gps_d <- gps_d[order(geo, match(tramo, TRAMOS))]
# Referencia: el multinomial de 10_ (departamento)
gp10 <- fread(file.path(TAB, "10_gps_tramos.csv"))
print(gps_d[, .(control_geo, tramo, b = round(b, 3), ee = round(ee, 3), pct = round(efecto_pct, 1), n_tramo)])

# =============================================================================
# (1) y (3) Bosque causal: departamento (como 18_) y distrito ortogonalizado
# =============================================================================
mf <- copy(mc)[!is.na(altitud)]
mf[, `:=`(costa = as.integer(region == "Coast"), selva = as.integer(region == "Amazon"),
          l_sup = log1p(fcoalesce(as.numeric(sup_ha), 0)), pasto_cult = fcoalesce(as.numeric(pasto_cult), 0),
          cl = as.integer(factor(upm_anio)), depto_num = as.integer(depto_cod))]
XV <- c(CTRL_22, "altitud", "costa", "selva", "puno", "depto_num", "anio", "l_exper", "l_sup", "pasto_cult")
if ("ndvi_seco" %in% names(mf) && mean(!is.na(mf$ndvi_seco)) > 0.95) {
  mf <- mf[!is.na(ndvi_seco) & !is.na(heladas)]; XV <- c(XV, "ndvi_seco", "heladas")
}
XV <- c("gen_repr", XV)
cat("n bosque:", nrow(mf), "\n")
bosque <- function(dt, ...) causal_forest(as.matrix(dt[, ..XV]), dt$ly, dt$gen_ia, sample.weights = dt$factor,
                                          clusters = dt$cl, num.trees = ARBOLES, num.threads = HILOS, seed = SEMILLA, ...)
ate_cf <- function(cf, sub = NULL, etq, geo_txt, rec_txt) {
  rbindlist(lapply(c(all = "ATE", treated = "ATT"), function(o) {
    ts <- if (o == "ATE") "all" else "treated"
    a <- if (is.null(sub)) average_treatment_effect(cf, target.sample = ts, method = "AIPW") else
      average_treatment_effect(cf, target.sample = ts, method = "AIPW", subset = sub)
    data.table(metodo = etq, control_geo = geo_txt, recorte = rec_txt, estimando = o,
               b = a[["estimate"]], ee = a[["std.err"]],
               n = if (is.null(sub)) length(cf$Y.orig) else sum(sub),
               tratados = if (is.null(sub)) sum(cf$W.orig) else sum(cf$W.orig[sub]))
  }))
}
# (i) Departamento como covariable ordinal (igual que 18_)
cf_dep <- bosque(mf)
k_dep <- cf_dep$W.hat >= 0.05 & cf_dep$W.hat <= 0.95
# (ii) Distrito: Y.hat y W.hat de modelos con efectos fijos de distrito y
# ronda, con ajuste cruzado en 5 particiones por UPM-ronda. Si el distrito
# de una observación no queda en la partición de ajuste, se usa la
# predicción de la muestra completa (se reporta cuántas).
md <- con_variacion(copy(mf), "gen_ia")[, w := factor / mean(factor)]
cruzado <- function(dd, f, familia = NULL, K = 5) {
  set.seed(SEMILLA)
  u <- unique(dd$upm_anio); pf <- setNames(sample(rep_len(1:K, length(u))), u)
  fold <- pf[dd$upm_anio]
  ajusta <- function(s) if (is.null(familia)) feols(f, s, weights = ~w, fixef.rm = "none", notes = FALSE) else
    suppressWarnings(feglm(f, s, family = familia, weights = ~w, notes = FALSE))
  completo <- predict(ajusta(dd), newdata = dd)
  pr <- rep(NA_real_, nrow(dd))
  for (k in 1:K) pr[fold == k] <- predict(ajusta(dd[fold != k]), newdata = dd[fold == k])
  respaldo <- is.na(pr); pr[respaldo] <- completo[respaldo]
  list(pred = pr, respaldo = mean(respaldo))
}
F_PS_F <- as.formula(paste("gen_ia ~ gen_repr +", ctrl, "+ altitud | ubigeo + anio"))
F_Y_F <- as.formula(paste("ly ~ gen_repr +", ctrl, "+ altitud | ubigeo + anio"))
wh <- cruzado(md, F_PS_F, binomial); yh <- cruzado(md, F_Y_F)
ok <- !is.na(wh$pred) & !is.na(yh$pred)
md <- md[ok]; W.hat <- pmin(pmax(wh$pred[ok], 0.01), 0.99); Y.hat <- yh$pred[ok]
cat("bosque distrito: n =", nrow(md), " respaldo W.hat:", round(wh$respaldo, 4), " Y.hat:", round(yh$respaldo, 4), "\n")
cf_dis <- bosque(md, Y.hat = Y.hat, W.hat = W.hat)
k_dis <- W.hat >= 0.05 & W.hat <= 0.95
bos <- rbind(ate_cf(cf_dep, NULL, "Causal forest", "Department", "none"),
             ate_cf(cf_dep, k_dep, "Causal forest", "Department", "[0.05, 0.95]"),
             ate_cf(cf_dis, NULL, "Causal forest", "District", "none"),
             ate_cf(cf_dis, k_dis, "Causal forest", "District", "[0.05, 0.95]"))
completar(bos)
rec_bos <- data.table(control_geo = c("Department", "District"), n_base = c(nrow(mf), nrow(md)),
                      pct_bajo_005 = c(100 * mean(cf_dep$W.hat < 0.05), 100 * mean(W.hat < 0.05)),
                      pct_sobre_095 = c(100 * mean(cf_dep$W.hat > 0.95), 100 * mean(W.hat > 0.95)),
                      pct_recortado = c(100 * mean(!k_dep), 100 * mean(!k_dis)),
                      pct_tratados_recortados = c(100 * mean(!k_dep[mf$gen_ia == 1]), 100 * mean(!k_dis[md$gen_ia == 1])),
                      n_fuera_distritos_sin_variacion = c(0L, nrow(mf) - nrow(md)),
                      tratados_fuera_distritos_sin_variacion = c(0L, sum(mf$gen_ia) - sum(md$gen_ia)))
print(bos[, .(control_geo, recorte, estimando, b = round(b, 3), ee = round(ee, 3), pct = round(efecto_pct, 1), n)])
print(rec_bos)

# ---- Tablas de (1): ATT y ATE con departamento y con distrito ---------------
geo_tab <- rbind(geo[, .(metodo, control_geo, recorte, estimando, b, ee, p, efecto_pct, ic_inf_pct, ic_sup_pct, n, tratados,
                         se_fuente = paste0("cluster bootstrap B=", B))],
                 bos[, .(metodo, control_geo, recorte, estimando, b, ee, p, efecto_pct, ic_inf_pct, ic_sup_pct, n, tratados,
                         se_fuente = "grf AIPW (PSU clusters)")])
geo_tab[metodo == "Causal forest", metodo := "CF"]
fwrite(geo_tab, file.path(TAB, "25_geo_distrito.csv"))
fwrite(gps_d, file.path(TAB, "25_gps_tramos_distrito.csv"))
sup <- rbind(cbind(propension = "Logit (AIPW/IPWRA)", rec_info), cbind(propension = "Causal forest W.hat", rec_bos))
fwrite(sup, file.path(TAB, "25_superposicion_recorte.csv"))

# Tabla de (3): sin recorte frente a recorte [0,05; 0,95]
g3 <- copy(geo_tab)[, fila := paste(metodo, estimando)]
g3[, col := paste(control_geo, fifelse(recorte == "none", "none", "trim"), sep = "_")]
g3[, cel := paste0(fmt(efecto_pct, 1), "|||", ic_txt(ic_inf_pct, ic_sup_pct))]
w3 <- dcast(g3, fila ~ col, value.var = "cel")[match(c("AIPW ATT", "IPWRA ATT", "CF ATT", "AIPW ATE", "IPWRA ATE", "CF ATE"), fila)]
nn3 <- dcast(g3[estimando == "ATE"], metodo ~ col, value.var = "n")
t3 <- w3[, .(Estimator = fila, `Dept., untrimmed` = Department_none, `Dept., trimmed` = Department_trim,
             `District, untrimmed` = District_none, `District, trimmed` = District_trim)]
sp <- function(pr, g, v) fmt(sup[propension == pr & control_geo == g][[v]], 1)
escribir_tex(t3, file.path(TAB, "25_superposicion.tex"), tamano = "\\footnotesize", sep_col = "3pt",
             caption = "AI yield differential before and after trimming the propensity score to [0.05, 0.95], ENA 2022--2025",
             label = "tab:overlap-trim",
             notas = paste0("Effect in per cent with 95\\% CI below. Trimming follows Crump et al. (2009): farms with estimated propensity outside [0.05, 0.95] are dropped and the estimator is re-run on the remaining sample. ",
                            "Share trimmed (all farms / AI adopters): logit, department ", sp("Logit (AIPW/IPWRA)", "Department", "pct_recortado"), "\\% / ", sp("Logit (AIPW/IPWRA)", "Department", "pct_tratados_recortados"),
                            "\\%; logit, district ", sp("Logit (AIPW/IPWRA)", "District", "pct_recortado"), "\\% / ", sp("Logit (AIPW/IPWRA)", "District", "pct_tratados_recortados"),
                            "\\%; forest, department ", sp("Causal forest W.hat", "Department", "pct_recortado"), "\\% / ", sp("Causal forest W.hat", "Department", "pct_tratados_recortados"),
                            "\\%; forest, district ", sp("Causal forest W.hat", "District", "pct_recortado"), "\\% / ", sp("Causal forest W.hat", "District", "pct_tratados_recortados"),
                            "\\%. District columns use only districts with both adopters and non-adopters (", format(nrow(mdv), big.mark = ","), " farms). ",
                            "The untrimmed ATE extrapolates outcome models to farms with almost no chance of adopting and is not reported as a main estimate; the ATT and the trimmed ATE are."),
             alinear = "lrrrr")

celda_pct <- function(pc, lo, hi) paste0(fmt(pc, 1), "|||", ic_txt(lo, hi))
g1 <- geo_tab[recorte == "none"]
g1[, fila := paste(metodo, estimando)]
w1 <- dcast(g1, fila ~ control_geo, value.var = c("efecto_pct", "ic_inf_pct", "ic_sup_pct", "n"))
orden1 <- c("AIPW ATT", "IPWRA ATT", "CF ATT", "AIPW ATE", "IPWRA ATE", "CF ATE")
w1 <- w1[match(orden1, fila)]
t1 <- w1[, .(Estimator = fila,
             `Department FE` = celda_pct(efecto_pct_Department, ic_inf_pct_Department, ic_sup_pct_Department),
             `n (Dept.)` = format(n_Department, big.mark = ","),
             `District FE` = celda_pct(efecto_pct_District, ic_inf_pct_District, ic_sup_pct_District),
             `n (District)` = format(n_District, big.mark = ","))]
escribir_tex(t1, file.path(TAB, "25_geo_distrito.tex"), tamano = "\\footnotesize",
             caption = "Doubly robust and causal-forest estimates of the AI yield differential controlling for department or for district, ENA 2022--2025",
             label = "tab:geo-district",
             notas = paste0("Effect in per cent, 100[exp(b) $-$ 1], with 95\\% confidence interval below. Department: logit propensity and arm-specific outcome models with department dummies (as in Table \\ref{tab:aipw}); the causal forest uses department as an ordinal covariate. ",
                            "District: logit propensity with district and round fixed effects (fixest::feglm) and arm-specific outcome regressions with district and round fixed effects, estimated in the ", length(unique(mdv$ubigeo)),
                            " districts that contain both adopters and non-adopters; the causal forest receives the outcome and propensity predictions of those models (5-fold cross-fitting by PSU) as Y.hat and W.hat. ",
                            "ATE in the district columns refers to farms in those districts (", fmt(100 * nrow(mdv) / nrow(mc), 1), "\\% of the sample, ", fmt(100 * sum(mdv$gen_ia) / sum(mc$gen_ia), 1), "\\% of AI adopters). ",
                            "Propensity bounded to [0.01, 0.99]; survey weights throughout. SE: ", B, " cluster bootstrap replications (AIPW, IPWRA) or grf doubly robust SE with PSU clusters (CF)."),
             alinear = "lrrrr")

gt <- dcast(gps_d, tramo ~ control_geo, value.var = c("b", "ee", "efecto_pct", "ic_inf_pct", "ic_sup_pct", "n_tramo"))
gt <- gt[match(TRAMOS, tramo)]
gt <- merge(gt, gp10[, .(tramo, b_mn = b, ee_mn = ee, pct_mn = efecto_pct)], by = "tramo", sort = FALSE)
t1b <- gt[, .(`Years since adoption` = tramo,
              `Multinomial GPS, Dept.` = paste0(fmt(pct_mn, 1), "|||(", fmt(ee_mn, 3), ")"),
              `Binary IPWRA, Dept.` = paste0(fmt(efecto_pct_Department, 1), "|||(", fmt(ee_Department, 3), ")"),
              `Binary IPWRA, District` = paste0(fmt(efecto_pct_District, 1), "|||(", fmt(ee_District, 3), ")"),
              `n bin (District)` = format(n_tramo_District, big.mark = ","))]
escribir_tex(t1b, file.path(TAB, "25_gps_tramos_distrito.tex"), tamano = "\\footnotesize",
             caption = "Maturation profile of the AI differential with propensity scores controlling for department or district, ENA 2022--2025",
             label = "tab:gps-district",
             notas = paste0("Effect in per cent relative to non-adopters (SE of the log coefficient in parentheses). Multinomial GPS: Table \\ref{tab:maturation}. Binary IPWRA: one logit per bin against non-adopters with department or district and round fixed effects, ATT odds weights times the expansion factor, and weighted regression with the same fixed effects and controls; ",
                            "with district FE only districts where the bin and non-adopters coexist are used. SE from ", nrow(g_bt), " cluster bootstrap replications."),
             alinear = "lrrrr")

# =============================================================================
# (2) Solo controles previos a la adopción
# =============================================================================
PRE <- "l_hato + l_exper"
tr_ia <- "i(ia_tramo, ref = 'none')"
especs <- list(
  full = list(etq = "Full (feeding, management, services)", x = paste("gen_repr +", ctrl)),
  pre_sires = list(etq = "Pre-adoption + improved sires", x = paste("gen_repr +", PRE)),
  pre = list(etq = "Pre-adoption only", x = PRE))
pre_res <- rbindlist(lapply(names(especs), function(k) {
  e <- especs[[k]]
  rbindlist(lapply(c(FALSE, TRUE), function(wt) {
    f1 <- as.formula(paste("ly ~ gen_ia +", e$x, "| ubigeo + anio"))
    f2 <- as.formula(paste("ly ~", tr_ia, "+", e$x, "| ubigeo + anio"))
    r1 <- tidy_mod(fe_mod(f1, m, wt), e$etq, "gen_ia")[termino == "gen_ia"][, tramo := "Binary"]
    r2 <- tidy_mod(fe_mod(f2, m[!is.na(ia_tramo)], wt), e$etq, "ia_tramo")[, tramo := sub(".*::", "", termino)]
    rbind(r1, r2)[, `:=`(controles = k, ponderado = wt)]
  }))
}))
# Diseño completo con departamento, solo controles previos (como col. 3 de 09_)
suppressMessages(library(survey)); options(survey.lonely.psu = "adjust")
ds <- svydesign(ids = ~upm_anio, strata = ~estrato_anio, weights = ~factor, data = m, nest = TRUE)
sv_pre <- tidy_mod(svyglm(as.formula(paste("ly ~ gen_ia + gen_repr +", PRE, "+ factor(depto_cod) + factor(region) + factor(anio)")), ds),
                   "Pre-adoption + improved sires", "gen_ia")[termino == "gen_ia"][, `:=`(tramo = "Binary", controles = "pre_sires_svy", ponderado = TRUE)]
pre_res <- rbind(pre_res, sv_pre, fill = TRUE)
fwrite(pre_res, file.path(TAB, "25_preadopcion.csv"))
print(pre_res[, .(controles, ponderado, tramo, b = round(b, 3), ee = round(ee, 3), pct = round(efecto_pct, 1), n)])
pr2 <- pre_res[controles != "pre_sires_svy"]
pr2[, col := paste0(controles, fifelse(ponderado, "_w", "_u"))]
pr2[, cel := paste0(fmt(efecto_pct, 1), "|||(", fmt(ee, 3), ")")]
w2 <- dcast(pr2, tramo ~ col, value.var = "cel")
w2 <- w2[match(c("Binary", TRAMOS), tramo)]
t2 <- w2[, .(Term = fifelse(tramo == "Binary", "AI (binary)", paste("AI", tramo, "years")),
             `Full, FE` = full_u, `Full, W` = full_w, `Pre + sires, FE` = pre_sires_u, `Pre + sires, W` = pre_sires_w,
             `Pre only, FE` = pre_u, `Pre only, W` = pre_w)]
escribir_tex(t2, file.path(TAB, "25_preadopcion.tex"), tamano = "\\footnotesize", sep_col = "3pt",
             caption = "AI yield differential with pre-adoption controls only versus the full specification, ENA 2022--2025",
             label = "tab:preadoption",
             notas = paste0("Effect in per cent (SE of the log coefficient in parentheses). All columns: district and year fixed effects, SE clustered by PSU within round; W = weighted by the expansion factor. ",
                            "Full: controls of Table \\ref{tab:differential} (stored forage, concentrate, minerals, milking practices, records, paddock rotation, vaccination, technical assistance, association, credit, log herd) and improved sires. ",
                            "Pre-adoption: log cattle head and log(1 + years in the activity); territory and round enter as fixed effects. Bins are estimated in separate regressions. ",
                            "Full survey design with department FE and pre-adoption controls plus sires: ", fmt(sv_pre$efecto_pct, 1), "\\% ", ic_txt(sv_pre$ic_inf_pct, sv_pre$ic_sup_pct), ". n = ", format(nrow(m), big.mark = ","), " before singleton removal."),
             alinear = "lrrrrrr")

# =============================================================================
# (4) Amontonamiento de los años declarados
# =============================================================================
ad <- m[gen_ia == 1]
dist_anios <- ad[, .(n = .N, n_pond = sum(factor)), by = .(anios = ia_anios)][order(anios)]
dist_anios[, grupo := fcase(anios <= 20, as.character(anios), anios <= 24, "21-24", anios == 25, "25",
                            anios <= 29, "26-29", anios == 30, "30", default = "31+")]
da <- dist_anios[, .(n = sum(n), n_pond = sum(n_pond)), by = grupo]
da[, `:=`(pct = 100 * n / sum(n), pct_pond = 100 * n_pond / sum(n_pond),
          amontonado = grupo %in% c("5", "10", "15", "20", "25", "30"))]
# Índice de Whipple adaptado: múltiplos de 5 entre 3 y 32 años, x5
wh_idx <- ad[ia_anios >= 3 & ia_anios <= 32, 500 * mean(ia_anios %% 5 == 0)]
da[, whipple_3_32 := wh_idx]
fwrite(da, file.path(TAB, "25_anios_distribucion.csv"))
cat("Whipple 3-32:", round(wh_idx), "; % en 5,10,15,20:", round(100 * ad[, mean(ia_anios %in% c(5, 10, 15, 20))], 1), "\n")
filas_da <- da[, .(`Years reported` = grupo, n = format(n, big.mark = ","), `%` = fmt(pct, 1), `% weighted` = fmt(pct_pond, 1))]
filas_da[da$amontonado, `Years reported` := paste0(`Years reported`, "*")]
escribir_tex(filas_da, file.path(TAB, "25_anios_distribucion.tex"), tamano = "\\footnotesize",
             caption = "Distribution of reported years since adoption of artificial insemination, ENA 2022--2025",
             label = "tab:years-heaping",
             notas = paste0("AI adopters in the estimation sample (n = ", format(nrow(ad), big.mark = ","), "). * multiples of five. ",
                            fmt(100 * ad[, mean(ia_anios %in% c(5, 10, 15, 20))], 1), "\\% of adopters report exactly 5, 10, 15 or 20 years; ",
                            "Whipple-type index for 3--32 years (share on multiples of five times 500) = ", round(wh_idx), " (100 = no heaping, 500 = all reports on multiples of five). Weighted: expansion factor."),
             alinear = "lrrr")

tramo_alt <- function(adopta, anios) factor(fifelse(adopta == 0, "none",
  as.character(cut(anios, c(-Inf, 3, 7, 12, Inf), labels = c("0-3", "4-7", "8-12", "13+")))),
  levels = c("none", "0-3", "4-7", "8-12", "13+"))
m[, ia_tramo_alt := tramo_alt(gen_ia, ia_anios)]
fx <- paste("gen_repr +", ctrl, "| ubigeo + anio")
amo <- list(
  base = list(etq = "Original bins", dt = m[!is.na(ia_tramo)], v = "ia_tramo"),
  alt = list(etq = "Alternative bins 0-3, 4-7, 8-12, 13+", dt = m[!is.na(ia_tramo_alt)], v = "ia_tramo_alt"),
  ex4 = list(etq = "Original bins, excluding 5, 10, 15, 20", dt = m[!is.na(ia_tramo) & !(gen_ia == 1 & ia_anios %in% c(5, 10, 15, 20))], v = "ia_tramo"),
  ex5 = list(etq = "Original bins, excluding all multiples of 5", dt = m[!is.na(ia_tramo) & !(gen_ia == 1 & ia_anios %% 5 == 0 & ia_anios > 0)], v = "ia_tramo"),
  altex = list(etq = "Alternative bins, excluding 5, 10, 15, 20", dt = m[!is.na(ia_tramo_alt) & !(gen_ia == 1 & ia_anios %in% c(5, 10, 15, 20))], v = "ia_tramo_alt"))
amon <- rbindlist(lapply(names(amo), function(k) {
  a <- amo[[k]]
  rbindlist(lapply(c(FALSE, TRUE), function(wt) {
    f <- as.formula(paste("ly ~ i(", a$v, ", ref = 'none') +", fx))
    r <- tidy_mod(fe_mod(f, a$dt, wt), a$etq, a$v)
    r[, tramo := sub(".*::", "", termino)]
    cnt <- a$dt[, .N, by = .(tramo = as.character(get(a$v)))]
    merge(r, cnt[, .(tramo, n_tramo = N)], by = "tramo")[, `:=`(variante = k, ponderado = wt)]
  }))
}))
amon[, orden := match(tramo, c("0-2", "3-5", "6-10", "11+", "0-3", "4-7", "8-12", "13+"))]
amon <- amon[order(variante, ponderado, orden)]
# ¿Se mantiene el perfil? primer tramo menor que el resto y diferencia
perfil <- amon[, .(primer = b[1], resto_min = min(b[-1]), salto = b[2] - b[1],
                   creciente_tras_primero = all(b[-1] > b[1])), by = .(variante, ponderado)]
fwrite(amon, file.path(TAB, "25_amontonamiento.csv"))
fwrite(perfil, file.path(TAB, "25_amontonamiento_perfil.csv"))
print(amon[, .(variante, ponderado, tramo, b = round(b, 3), ee = round(ee, 3), pct = round(efecto_pct, 1), n_tramo)])
print(perfil)
amon[, cel := paste0(fmt(efecto_pct, 1), "|||(", fmt(ee, 3), ")")]
amon[, pos := orden - fifelse(orden > 4, 4L, 0L)]
w4 <- dcast(amon, variante + ponderado ~ pos, value.var = "cel")
w4n <- dcast(amon, variante + ponderado ~ pos, value.var = "tramo")
w4 <- w4[match(paste(rep(names(amo), each = 2), c(FALSE, TRUE)), paste(variante, ponderado))]
w4n <- w4n[match(paste(rep(names(amo), each = 2), c(FALSE, TRUE)), paste(variante, ponderado))]
etq_amo <- sapply(amo, `[[`, "etq")
t4 <- data.table(Specification = paste0(etq_amo[w4$variante], fifelse(w4$ponderado, ", W", ", FE")),
                 Bins = apply(w4n[, c("1", "2", "3", "4")], 1, paste, collapse = " / "),
                 `Bin 1` = w4$`1`, `Bin 2` = w4$`2`, `Bin 3` = w4$`3`, `Bin 4` = w4$`4`)
escribir_tex(t4, file.path(TAB, "25_amontonamiento.tex"), tamano = "\\footnotesize", sep_col = "3pt",
             caption = "Maturation profile of the AI differential under alternative bins and excluding heaped years, ENA 2022--2025",
             label = "tab:heaping",
             notas = paste("Effect in per cent relative to non-adopters (SE of the log coefficient in parentheses), by bin in the order listed under Bins. District and year FE, controls of Table \\ref{tab:differential} and improved sires; FE = unweighted, W = weighted by the expansion factor; SE clustered by PSU within round.",
                           "Exclusion rows drop AI adopters who report the heaped values (non-adopters are kept)."),
             alinear = "llrrrr")

# =============================================================================
# (8) Error estándar: UPM repetidas y nivel de agrupación
# =============================================================================
b[, upm_id := paste(ubigeo, upm, sep = "_")]
rep_upm <- rbindlist(lapply(list(`2015-2019` = 2015:2019, `2022-2025` = 2022:2025, `2015-2025` = c(2015:2019, 2022:2025)), function(rr) {
  u <- unique(b[en_muestra & anio %in% rr, .(upm_id, anio)])[, .N, by = upm_id]
  data.table(upm = nrow(u), en_2_o_mas_rondas = sum(u$N >= 2), pct_repetidas = 100 * mean(u$N >= 2), max_rondas = max(u$N))
}), idcol = "periodo")
fwrite(rep_upm, file.path(TAB, "25_upm_repetidas.csv"))
print(rep_upm)
m[, upm_id := paste(ubigeo, upm, sep = "_")]
m15 <- b[en_muestra & anio %in% 2015:2019 & !is.na(gen_any)]
m15 <- m15[complete.cases(m15[, c("ly", "gen_any", CTRL_15), with = FALSE])]
f22 <- as.formula(paste("ly ~ gen_ia + gen_repr +", ctrl, "| ubigeo + anio"))
f15 <- as.formula(paste("ly ~ gen_any +", paste(CTRL_15, collapse = " + "), "| ubigeo + anio"))
# (la agrupación en dos vías distrito x ronda se descartó: con 4-5 rondas la
# dimensión ronda tiene muy pocos grupos para una varianza confiable)
agr <- list(`PSU within round` = ~upm_anio, `PSU (across rounds)` = ~upm_id, District = ~ubigeo)
ees <- rbindlist(lapply(list(list("AI, 2022-2025, FE", f22, m, FALSE, "gen_ia"), list("AI, 2022-2025, FE weighted", f22, m, TRUE, "gen_ia"),
                             list("Any technique, 2015-2019, FE", f15, m15, FALSE, "gen_any"), list("Any technique, 2015-2019, FE weighted", f15, m15, TRUE, "gen_any")),
                        function(s) {
  mod <- fe_mod(s[[2]], s[[3]], s[[4]])
  rbindlist(lapply(names(agr), function(a) {
    ct <- coeftable(summary(mod, cluster = agr[[a]]))[s[[5]], ]
    data.table(modelo = s[[1]], agrupacion = a, b = ct[[1]], ee = ct[[2]], n = nobs(mod),
               grupos = uniqueN(s[[3]][[all.vars(agr[[a]])]]))
  }))
}))
ees[, ratio_vs_upm_ronda := ee / ee[agrupacion == "PSU within round"], by = modelo]
completar(ees)
fwrite(ees, file.path(TAB, "25_errores_estandar.csv"))
print(ees[, .(modelo, agrupacion, b = round(b, 3), ee = round(ee, 4), ratio = round(ratio_vs_upm_ronda, 2), grupos)])
ees[, cel := paste0(fmt(ee, 3), "|||", ic_txt(ic_inf_pct, ic_sup_pct))]
w8 <- dcast(ees, agrupacion ~ modelo, value.var = "cel")[match(names(agr), agrupacion)]
setnames(w8, "agrupacion", "Clustering")
setcolorder(w8, c("Clustering", "AI, 2022-2025, FE", "AI, 2022-2025, FE weighted", "Any technique, 2015-2019, FE", "Any technique, 2015-2019, FE weighted"))
setnames(w8, c("Clustering", "AI 22--25, FE", "AI 22--25, W", "Any 15--19, FE", "Any 15--19, W"))
escribir_tex(w8, file.path(TAB, "25_errores_estandar.tex"), tamano = "\\footnotesize", sep_col = "3pt",
             caption = "Standard error of the genetic-improvement coefficient under alternative clustering",
             label = "tab:clusters",
             notas = paste0("SE of the log coefficient with the 95\\% CI of the effect in per cent below. Point estimates as in Table \\ref{tab:differential} (columns 1, 2, 6, 7). ",
                            "PSU identifiers (district + PSU code) do not repeat across the 2022--2025 rounds (", rep_upm[periodo == "2022-2025", en_2_o_mas_rondas], " repeated PSUs), so PSU within round and PSU coincide there; ",
                            "in 2015--2019 ", fmt(rep_upm[periodo == "2015-2019", pct_repetidas], 1), "\\% of PSUs appear in two or more rounds. Districts: ",
                            format(uniqueN(m$ubigeo), big.mark = ","), " (2022--2025) and ", format(uniqueN(m15$ubigeo), big.mark = ","), " (2015--2019)."),
             alinear = "lrrrr")

# =============================================================================
# Resumen: todas las variantes del diferencial principal de la IA
# =============================================================================
d9 <- fread(file.path(TAB, "09_diferencial.csv"))
fd <- as.formula(paste("ly ~ gen_ia + gen_repr +", ctrl, "| depto_cod + region + anio"))
dep_u <- tidy_mod(fe_mod(fd, m, FALSE), "dep_u", "gen_ia")[termino == "gen_ia"]
dep_w <- tidy_mod(fe_mod(fd, m, TRUE), "dep_w", "gen_ia")[termino == "gen_ia"]
fila <- function(est, geo_txt, ctr, rec, estd, b, ee, n, src) data.table(Estimator = est, Geography = geo_txt, Controls = ctr,
  Trimming = rec, Estimand = estd, b = b, ee = ee, n = n, fuente = src)
g9 <- function(k) d9[modelo == k & termino == "gen_ia"]
pg <- function(ctr, w) pre_res[controles == ctr & ponderado == w & tramo == "Binary"]
res <- rbind(
  fila("OLS FE", "District", "Full", "none", "Conditional", g9("(1) AI & sires, FE")$b, g9("(1) AI & sires, FE")$ee, g9("(1) AI & sires, FE")$n, "09"),
  fila("OLS FE, weighted", "District", "Full", "none", "Conditional", g9("(2) AI & sires, FE weighted")$b, g9("(2) AI & sires, FE weighted")$ee, g9("(2) AI & sires, FE weighted")$n, "09"),
  fila("OLS FE", "Department", "Full", "none", "Conditional", dep_u$b, dep_u$ee, dep_u$n, "25"),
  fila("OLS FE, weighted", "Department", "Full", "none", "Conditional", dep_w$b, dep_w$ee, dep_w$n, "25"),
  fila("Survey design (svyglm)", "Department", "Full", "none", "Conditional", g9("(3) AI & sires, survey design, dept FE")$b, g9("(3) AI & sires, survey design, dept FE")$ee, g9("(3) AI & sires, survey design, dept FE")$n, "09"),
  fila("OLS FE", "District", "Pre-adoption + sires", "none", "Conditional", pg("pre_sires", FALSE)$b, pg("pre_sires", FALSE)$ee, pg("pre_sires", FALSE)$n, "25"),
  fila("OLS FE, weighted", "District", "Pre-adoption + sires", "none", "Conditional", pg("pre_sires", TRUE)$b, pg("pre_sires", TRUE)$ee, pg("pre_sires", TRUE)$n, "25"),
  fila("OLS FE", "District", "Pre-adoption only", "none", "Conditional", pg("pre", FALSE)$b, pg("pre", FALSE)$ee, pg("pre", FALSE)$n, "25"),
  fila("OLS FE, weighted", "District", "Pre-adoption only", "none", "Conditional", pg("pre", TRUE)$b, pg("pre", TRUE)$ee, pg("pre", TRUE)$n, "25"),
  fila("Survey design (svyglm)", "Department", "Pre-adoption + sires", "none", "Conditional", sv_pre$b, sv_pre$ee, sv_pre$n, "25"),
  geo_tab[, fila(fifelse(metodo == "CF", "Causal forest", metodo), control_geo, "Full", recorte, estimando, b, ee, n, "25")],
  fila("OLS FE, weighted", "District", "Full", "none", "Conditional (SE clustered by district)",
       ees[modelo == "AI, 2022-2025, FE weighted" & agrupacion == "District", b], ees[modelo == "AI, 2022-2025, FE weighted" & agrupacion == "District", ee],
       ees[modelo == "AI, 2022-2025, FE weighted" & agrupacion == "District", n], "25"))
completar(res)
# Qué estimando es defendible: ATT sin recorte (la propensión de los
# adoptantes no llega a 1) y ATE recortado; el ATE sin recorte depende de
# extrapolar a casi la mitad de la muestra con propensión < 0,05.
res[, defendible := fcase(Estimand == "ATE" & Trimming == "none", "no (extrapolates to e < 0.05)",
                          Estimand == "ATE" & Trimming != "none", "yes (overlap population)",
                          Estimand == "ATT", "yes", default = "")]
fwrite(res, file.path(TAB, "25_resumen_robustez.csv"))
print(res[, .(Estimator, Geography, Controls, Trimming, Estimand, pct = round(efecto_pct, 1), lo = round(ic_inf_pct, 1), hi = round(ic_sup_pct, 1), n)])
tr <- res[, .(Estimator, Geography = sub("Department", "Dept.", Geography), Controls, Trim = fifelse(Trimming == "none", "--", "0.05--0.95"),
              Estimand = sub(" \\(SE clustered by district\\)", "$^{a}$", Estimand),
              `%` = fmt(efecto_pct, 1), `95% CI` = ic_txt(ic_inf_pct, ic_sup_pct), n = format(n, big.mark = ","),
              Def. = fifelse(defendible == "", "", fifelse(startsWith(defendible, "yes"), "yes", "no")))]
# tex_escapar escaparía el superíndice; se arma con escapar = TRUE y se
# restituye después
f_res <- file.path(TAB, "25_resumen_robustez.tex")
escribir_tex(tr, f_res, tamano = "\\footnotesize", sep_col = "3pt",
             caption = "Summary of variants of the AI yield differential, ENA 2022--2025",
             label = "tab:robust-new",
             notas = paste0("Effect in per cent, 100[exp(b) $-$ 1]. Full controls: Table \\ref{tab:differential}; pre-adoption: log cattle head and log(1 + years in the activity), with territory and round as fixed effects. ",
                            "Conditional = regression coefficient; ATE/ATT from AIPW, IPWRA or causal forests (CF). Trimming: propensity score within [0.05, 0.95] (Crump et al., 2009); untrimmed AI propensity is below 0.05 for ",
                            fmt(rec_bos[control_geo == "Department", pct_bajo_005], 1), "\\% of farms (forest, department) and ", fmt(rec_info[control_geo == "Department", pct_bajo_005], 1), "\\% (logit, department). ",
                            "District ATE refers to districts with both adopters and non-adopters. Def. = estimand identified without extrapolation beyond the overlap region. $^{a}$ SE clustered by district instead of PSU. ",
                            "SE: PSU-clustered (regressions), ", B, " cluster bootstrap replications (AIPW, IPWRA), grf doubly robust (CF)."),
             alinear = "lllllrrrl")
txt <- readLines(f_res); txt <- gsub("\\$\\\\textasciicircum\\{\\}\\{a\\}\\$|\\\\\\$\\^\\{a\\}\\\\\\$", "$^{a}$", txt)
writeLines(txt, f_res, useBytes = TRUE)
guardar_sesion("25_revision")
