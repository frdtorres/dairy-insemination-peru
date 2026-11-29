# =============================================================================
# 10_maduracion.R  Curva de maduración: años desde la adopción y rendimiento
# -----------------------------------------------------------------------------
# Qué hace : (a) tramos de años con IA y con reproductores mejorados (0-2, 3-5,
#                6-10, 11+) contra no adoptantes, con efectos fijos de distrito
#                y año, sin ponderar y ponderado;
#            (b) contraste adoptantes antiguos (3+ años) contra recientes
#                (0-2), solo entre adoptantes: compara productores que ya
#                eligieron adoptar, y por eso es menos vulnerable a la
#                selección que adoptante contra no adoptante;
#            (c) IPWRA y AIPW para el binario IA (ATT y ATE), con puntaje de
#                propensión logit y diagnóstico de balance;
#            (d) puntaje de propensión generalizado para el tratamiento
#                multivalor (tramos), con pesos inversos estabilizados y ajuste
#                por regresión;
#            (e) dosis-respuesta continua entre adoptantes (Hirano e Imbens,
#                2004) sobre log(1 + años).
#            Errores de (c)-(e) por bootstrap de UPM dentro de ronda (B = 200,
#            4 núcleos). Todo con el factor de expansión como peso.
# Lee      : data/processed/base_analitica.csv
# Escribe  : results/tables/10_tramos.csv/.tex, 10_antiguos_recientes.csv/.tex,
#            10_aipw.csv/.tex, 10_balance.csv, 10_gps_tramos.csv, 10_dosis_respuesta.csv
# Tarda    : unos 10 minutos (el bootstrap es lo lento)
# =============================================================================

source("R/00_setup.R")
suppressMessages({library(fixest); library(nnet)})
setFixest_nthreads(1)   # el paralelismo lo usa el bootstrap
B <- 200

b <- leer_base()
m <- b[en_muestra & anio >= 2022 & !is.na(gen_ia)]
m <- m[complete.cases(m[, c("ly", "gen_ia", "gen_repr", CTRL_22), with = FALSE])]
ctrl <- paste(CTRL_22, collapse = " + ")

# -----------------------------------------------------------------------------
# (a) Tramos con efectos fijos
# -----------------------------------------------------------------------------
fa_ia <- as.formula(paste("ly ~ i(ia_tramo, ref = 'none') + gen_repr +", ctrl, "| ubigeo + anio"))
fa_rp <- as.formula(paste("ly ~ i(repr_tramo, ref = 'none') + gen_ia +", ctrl, "| ubigeo + anio"))
mi <- m[!is.na(ia_tramo)]; mr <- m[!is.na(repr_tramo)]
tram <- rbindlist(list(
  tidy_mod(feols(fa_ia, mi, cluster = ~upm_anio), "AI, FE", "ia_tramo"),
  tidy_mod(feols(fa_ia, mi, weights = ~factor, cluster = ~upm_anio), "AI, FE weighted", "ia_tramo"),
  tidy_mod(feols(fa_rp, mr, cluster = ~upm_anio), "Improved sires, FE", "repr_tramo"),
  tidy_mod(feols(fa_rp, mr, weights = ~factor, cluster = ~upm_anio), "Improved sires, FE weighted", "repr_tramo")))
tram[, tramo := sub(".*::", "", termino)]
# Adoptantes por tramo en la muestra, para leer la precisión de cada punto
cnt <- rbind(mi[, .N, by = .(tramo = as.character(ia_tramo))][, tec := "AI"],
             mr[, .N, by = .(tramo = as.character(repr_tramo))][, tec := "Improved sires"])
tram[, tec := fifelse(grepl("^AI", modelo), "AI", "Improved sires")]
tram <- merge(tram, cnt, by = c("tec", "tramo"), all.x = TRUE)
setnames(tram, "N", "n_tramo")
# Igualdad del tramo 0-2 con el 3-5 (¿hay salto al tercer año?)
prueba <- function(mod, a, c) { v <- vcov(mod); k <- names(coef(mod))
  ia <- grep(paste0("::", a, "$"), k); ic <- grep(paste0("::", c, "$"), k)
  d <- coef(mod)[ic] - coef(mod)[ia]; se <- sqrt(v[ic, ic] + v[ia, ia] - 2 * v[ia, ic])
  data.table(dif = d, ee = se, p = 2 * pnorm(-abs(d / se))) }
mod_ia_w <- feols(fa_ia, mi, weights = ~factor, cluster = ~upm_anio)
mod_ia_u <- feols(fa_ia, mi, cluster = ~upm_anio)
pr <- rbind(cbind(modelo = "AI, FE", contraste = "3-5 minus 0-2", prueba(mod_ia_u, "0-2", "3-5")),
            cbind(modelo = "AI, FE weighted", contraste = "3-5 minus 0-2", prueba(mod_ia_w, "0-2", "3-5")))
fwrite(tram, file.path(TAB, "10_tramos.csv"))
fwrite(pr, file.path(TAB, "10_tramos_prueba_salto.csv"))
print(tram[, .(modelo, tramo, b = round(b, 3), ee = round(ee, 3), p = signif(p, 2), pct = round(efecto_pct, 1), n_tramo)])
print(pr)

# -----------------------------------------------------------------------------
# (b) Antiguos contra recientes, solo adoptantes
# -----------------------------------------------------------------------------
ar <- function(dt, trat, otro, fe, w, etq) {
  f <- as.formula(paste("ly ~", trat, "+", otro, "+", ctrl, "|", fe, "+ anio"))
  mod <- if (w) feols(f, dt, weights = ~factor, cluster = ~upm_anio) else feols(f, dt, cluster = ~upm_anio)
  tidy_mod(mod, etq, trat)[termino == trat]
}
ai <- m[gen_ia == 1 & !is.na(ia_antiguo)]
ar_ <- m[gen_repr == 1 & !is.na(repr_antiguo)]
antig <- rbindlist(list(
  ar(ai, "ia_antiguo", "gen_repr", "ubigeo", FALSE, "AI adopters, district FE"),
  ar(ai, "ia_antiguo", "gen_repr", "ubigeo", TRUE, "AI adopters, district FE, weighted"),
  ar(ai, "ia_antiguo", "gen_repr", "depto_cod", FALSE, "AI adopters, department FE"),
  ar(ai, "ia_antiguo", "gen_repr", "depto_cod", TRUE, "AI adopters, department FE, weighted"),
  ar(ar_, "repr_antiguo", "gen_ia", "ubigeo", FALSE, "Sire adopters, district FE"),
  ar(ar_, "repr_antiguo", "gen_ia", "ubigeo", TRUE, "Sire adopters, district FE, weighted"),
  ar(ar_, "repr_antiguo", "gen_ia", "depto_cod", FALSE, "Sire adopters, department FE"),
  ar(ar_, "repr_antiguo", "gen_ia", "depto_cod", TRUE, "Sire adopters, department FE, weighted")))
antig[, adoptantes := fifelse(grepl("^AI", modelo), nrow(ai), nrow(ar_))]
fwrite(antig, file.path(TAB, "10_antiguos_recientes.csv"))
print(antig[, .(modelo, b = round(b, 3), ee = round(ee, 3), p = signif(p, 2), pct = round(efecto_pct, 1), n)])
abrev <- function(x) { x <- sub("^AI adopters", "AI", x); x <- sub("^Sire adopters", "Sires", x)
  x <- sub("district FE", "D", x); x <- sub("department FE", "Dp", x); sub(", weighted", ", W", x) }
escribir_tex(antig[, .(Sample = abrev(modelo), `Old vs recent` = celda(b, ee, p),
                       `Effect (%)` = fmt(efecto_pct, 1), N = format(n, big.mark = ","))],
             file.path(TAB, "10_antiguos_recientes.tex"),
             caption = "Old versus recent adopters: yield differential among adopters only, ENA 2022--2025",
             label = "tab:oldrecent",
             notas = paste("Dependent variable: log litres per cow per year. Sample restricted to adopters of the technique with reported years since adoption.",
                           "Old = 3 or more years since adoption; recent = 0--2 years. Controls as in Table \\ref{tab:differential}, plus the other genetic technique.",
                           "Fixed effects with year: D = district, Dp = department; W = weighted by the expansion factor.",
                           "Standard errors clustered by PSU within round. Singletons in the fixed effects are dropped, so N is smaller with district FE."))

# -----------------------------------------------------------------------------
# (c) IPWRA y AIPW para el binario IA
# -----------------------------------------------------------------------------
# Covariables del puntaje: controles, la otra técnica, departamento, región,
# banda de altitud y ronda. Distrito no entra al logit (más de mil niveles con
# pocos adoptantes cada uno harían separación perfecta).
mc <- m[!is.na(alt_banda) & !is.na(region)]
X <- model.matrix(as.formula(paste("~ gen_repr +", ctrl, "+ factor(depto_cod) + factor(region) + alt_banda + factor(anio)")), mc)
y <- mc$ly; t <- mc$gen_ia; w <- mc$factor / mean(mc$factor)

dr <- function(X, y, t, w) {
  ps <- suppressWarnings(glm.fit(X, t, weights = w, family = quasibinomial()))
  e <- pmin(pmax(ps$fitted.values, 0.01), 0.99)
  m1 <- lm.wfit(X[t == 1, , drop = FALSE], y[t == 1], w[t == 1])
  m0 <- lm.wfit(X[t == 0, , drop = FALSE], y[t == 0], w[t == 0])
  b1 <- m1$coefficients; b1[is.na(b1)] <- 0; b0 <- m0$coefficients; b0[is.na(b0)] <- 0
  mu1 <- drop(X %*% b1); mu0 <- drop(X %*% b0)
  ate <- sum(w * (mu1 - mu0 + t * (y - mu1) / e - (1 - t) * (y - mu0) / (1 - e))) / sum(w)
  att <- sum(w * (t * (y - mu0) - (1 - t) * e / (1 - e) * (y - mu0))) / sum(w * t)
  # IPWRA (ATT): mínimos cuadrados ponderados con pesos de odds en los controles
  wa <- w * (t + (1 - t) * e / (1 - e))
  ra <- lm.wfit(cbind(t, X), y, wa)$coefficients[1]
  ra_ate_w <- w * (t / e + (1 - t) / (1 - e))
  ra_ate <- lm.wfit(cbind(t, X), y, ra_ate_w)$coefficients[1]
  c(aipw_ate = ate, aipw_att = att, ipwra_att = unname(ra), ipwra_ate = unname(ra_ate))
}
est <- dr(X, y, t, w)
mcb <- copy(mc)
bt <- boot_upm(mcb, function(dd) {
  Xb <- model.matrix(as.formula(paste("~ gen_repr +", ctrl, "+ factor(depto_cod) + factor(region) + alt_banda + factor(anio)")), dd)
  dr(Xb, dd$ly, dd$gen_ia, dd$factor / mean(dd$factor))
}, B = B)
aipw <- data.table(estimador = names(est), b = est, ee = apply(bt, 2, sd), B = nrow(bt), n = nrow(mc), tratados = sum(t))
aipw[, `:=`(p = 2 * pnorm(-abs(b / ee)), efecto_pct = 100 * (exp(b) - 1),
            ic_inf_pct = 100 * (exp(b - 1.96 * ee) - 1), ic_sup_pct = 100 * (exp(b + 1.96 * ee) - 1))]
fwrite(aipw, file.path(TAB, "10_aipw.csv"))
print(aipw)

# Balance: diferencias estandarizadas antes y después de los pesos ATT
ps <- suppressWarnings(glm.fit(X, t, weights = w, family = quasibinomial()))
e <- pmin(pmax(ps$fitted.values, 0.01), 0.99)
wat <- w * (t + (1 - t) * e / (1 - e))
vb <- c("gen_repr", CTRL_22)
bal <- rbindlist(lapply(vb, function(v) {
  x <- mc[[v]]
  s <- sqrt((var(x[t == 1]) + var(x[t == 0])) / 2)
  dm <- function(ww) (weighted.mean(x[t == 1], ww[t == 1]) - weighted.mean(x[t == 0], ww[t == 0])) / s
  data.table(variable = v, smd_sin_pesos = dm(w), smd_con_pesos_att = dm(wat))
}))
bal <- rbind(bal, data.table(variable = "puntaje: rango tratados",
                             smd_sin_pesos = min(e[t == 1]), smd_con_pesos_att = max(e[t == 1])))
fwrite(bal, file.path(TAB, "10_balance.csv"))
print(bal)

etq_est <- c(aipw_att = "AIPW, ATT", ipwra_att = "IPWRA, ATT", aipw_ate = "AIPW, ATE", ipwra_ate = "IPWRA, ATE")
escribir_tex(aipw[match(names(etq_est), estimador), .(Estimator = etq_est[estimador], `Coefficient (log points)` = celda(b, ee, p),
                       `Effect (%)` = fmt(efecto_pct, 1), `95% CI (%)` = paste0("[", fmt(ic_inf_pct, 1), ", ", fmt(ic_sup_pct, 1), "]"))],
             file.path(TAB, "10_aipw.tex"),
             caption = "Doubly robust estimates of the yield differential associated with artificial insemination, ENA 2022--2025",
             label = "tab:aipw",
             notas = paste0("Propensity score: logit on the controls of Table \\ref{tab:differential}, improved sires, department, natural region, altitude band and round; trimmed to [0.01, 0.99]. ",
                            "Outcome models: weighted least squares by treatment arm. All estimates use the expansion factor. Standard errors from ", nrow(bt),
                            " cluster bootstrap replications (PSU resampled within round). n = ", format(nrow(mc), big.mark = ","), ", AI adopters = ", format(sum(t), big.mark = ","), "."))

# -----------------------------------------------------------------------------
# (d) Puntaje de propensión generalizado para los tramos (multivalor)
# -----------------------------------------------------------------------------
mg <- mc[!is.na(ia_tramo)]
gps_tramos <- function(dd) {
  dd <- copy(dd); dd[, ia_tramo := droplevels(ia_tramo)]
  fx <- as.formula(paste("ia_tramo ~ gen_repr +", ctrl, "+ factor(region) + alt_banda + factor(anio) + factor(depto_cod)"))
  mn <- multinom(fx, dd, weights = factor / mean(factor), trace = FALSE, maxit = 300, MaxNWts = 5000)
  P <- fitted(mn)
  pt <- P[cbind(seq_len(nrow(dd)), match(as.character(dd$ia_tramo), colnames(P)))]
  marg <- dd[, .(pm = sum(factor)), by = ia_tramo][, pm := pm / sum(pm)]
  dd[, pm := marg$pm[match(ia_tramo, marg$ia_tramo)]]
  dd[, wg := factor * pm / pmax(pt, 0.01)]
  # Recorte de pesos extremos al percentil 99 para que pocos casos no dominen
  dd[, wg := pmin(wg, quantile(wg, 0.99))]
  f <- as.formula(paste("ly ~ ia_tramo + gen_repr +", ctrl, "+ factor(region) + alt_banda + factor(anio) + factor(depto_cod)"))
  cf <- coef(lm(f, dd, weights = wg))
  cf[grep("^ia_tramo", names(cf))]
}
g_est <- gps_tramos(mg)
g_bt <- boot_upm(mg, gps_tramos, B = B)
gps <- data.table(tramo = sub("ia_tramo", "", names(g_est)), b = g_est, ee = apply(g_bt, 2, sd), B = nrow(g_bt), n = nrow(mg))
gps[, `:=`(p = 2 * pnorm(-abs(b / ee)), efecto_pct = 100 * (exp(b) - 1),
           ic_inf_pct = 100 * (exp(b - 1.96 * ee) - 1), ic_sup_pct = 100 * (exp(b + 1.96 * ee) - 1))]
fwrite(gps, file.path(TAB, "10_gps_tramos.csv"))
print(gps)

# Tabla de tramos para el manuscrito: FE sin ponderar, FE ponderado y GPS
tram[, cel := celda(b, ee, p)]
ttab <- merge(dcast(tram, tramo ~ modelo, value.var = "cel"), gps[, .(tramo, `AI, GPS-IPW + RA` = celda(b, ee, p))], by = "tramo", all.x = TRUE)
ttab <- ttab[match(c("0-2", "3-5", "6-10", "11+"), tramo)]
ncnt <- dcast(cnt, tramo ~ tec, value.var = "N")
ttab <- merge(ttab, ncnt[, .(tramo, `n AI` = AI, `n sires` = `Improved sires`)], by = "tramo", sort = FALSE)
setnames(ttab, "tramo", "Years since adoption")
setcolorder(ttab, c("Years since adoption", "AI, FE", "AI, FE weighted", "AI, GPS-IPW + RA",
                    "Improved sires, FE", "Improved sires, FE weighted", "n AI", "n sires"))
fwrite(ttab, file.path(TAB, "10_tramos_tabla.csv"))
escribir_tex(ttab, file.path(TAB, "10_tramos.tex"),
             caption = "Maturation curve: yield differential by years since adoption, relative to non-adopters, ENA 2022--2025",
             label = "tab:maturation",
             notas = paste0("Dependent variable: log litres per cow per year. Coefficients on years-since-adoption bins (reference: non-adopters of the technique). ",
                            "FE columns: district and year fixed effects, controls of Table \\ref{tab:differential} and the other technique; SE clustered by PSU within round. ",
                            "GPS-IPW + RA: multinomial generalised propensity score, stabilised inverse-probability weights times the expansion factor (trimmed at p99), with regression adjustment; SE from ",
                            nrow(g_bt), " cluster bootstrap replications. Adopters who did not report years are excluded."))

# -----------------------------------------------------------------------------
# (e) Dosis-respuesta continua entre adoptantes de IA (Hirano e Imbens)
# -----------------------------------------------------------------------------
md <- mc[gen_ia == 1 & !is.na(ia_anios)]
md[, T := log1p(pmin(ia_anios, 40))]
grilla <- c(1, 2, 3, 4, 5, 7, 10, 15, 20, 25)
drf <- function(dd) {
  Xg <- model.matrix(as.formula(paste("~ gen_repr +", ctrl, "+ factor(region) + alt_banda + factor(anio)")), dd)
  ww <- dd$factor / mean(dd$factor)
  ft <- lm.wfit(Xg, dd$T, ww)
  mu <- drop(Xg %*% ifelse(is.na(ft$coefficients), 0, ft$coefficients))
  s <- sqrt(sum(ww * ft$residuals^2) / (sum(ww) - ft$rank))
  R <- dnorm(dd$T, mu, s)
  fo <- lm(ly ~ T + I(T^2) + R + I(R^2) + I(T * R), data = data.frame(ly = dd$ly, T = dd$T, R = R), weights = ww)
  sapply(grilla, function(a) {
    ta <- log1p(a); ra <- dnorm(ta, mu, s)
    sum(ww * predict(fo, newdata = data.frame(T = ta, R = ra))) / sum(ww)
  })
}
d_est <- drf(md)
d_bt <- boot_upm(md, drf, B = B)
# Se reporta en diferencia contra 1 año, para leer la ganancia de la maduración
rel <- sweep(d_bt, 1, d_bt[, 1])
dosis <- data.table(anios = grilla, log_rend = d_est, ee_log_rend = apply(d_bt, 2, sd),
                    dif_vs_1 = d_est - d_est[1], ee_dif_vs_1 = apply(rel, 2, sd),
                    litros = exp(d_est), B = nrow(d_bt), n = nrow(md))
dosis[, `:=`(dif_pct = 100 * (exp(dif_vs_1) - 1),
             ic_inf_pct = 100 * (exp(dif_vs_1 - 1.96 * ee_dif_vs_1) - 1),
             ic_sup_pct = 100 * (exp(dif_vs_1 + 1.96 * ee_dif_vs_1) - 1))]
fwrite(dosis, file.path(TAB, "10_dosis_respuesta.csv"))
print(dosis)
guardar_sesion("10_maduracion")
