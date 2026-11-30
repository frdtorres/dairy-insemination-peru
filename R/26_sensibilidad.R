# =============================================================================
# 26_sensibilidad.R  Sensibilidad del diferencial de la IA a confusión no observada
# -----------------------------------------------------------------------------
# Qué hace : dos medidas de sensibilidad del diferencial principal de la
#            inseminación artificial (IA) a un confusor no observado.
#            (1) E-value (VanderWeele y Ding, 2017; doi:10.7326/M16-2607) del
#                estimador y de su límite de confianza más cercano a 1, en dos
#                versiones: (a) aproximación para resultados continuos del
#                artículo: d = b / DE(log rendimiento), RR ~ exp(0,91 d);
#                (b) la razón de medias geométricas exp(b) tratada como RR.
#                E = RR + sqrt(RR (RR - 1)); si el límite cruza 1, E = 1.
#                Se calcula para MCO con efectos fijos de distrito (sin
#                ponderar y ponderado) y para AIPW e IPWRA con distrito (ATT).
#            (2) delta de Oster (2019; doi:10.1080/07350015.2016.1227711) del
#                modelo de efectos fijos de distrito, con R2max = 1,3 R2 del
#                modelo largo, y el coeficiente ajustado por sesgo con
#                delta = 1. Fórmula exacta de psacalc (Oster), escrita aquí
#                porque robomit no está instalado. Dos versiones:
#                (A) regresión corta = IA sola; larga = IA + reproductores +
#                    controles + efectos fijos de distrito y ronda (R2 total);
#                (B) los efectos fijos van en ambas regresiones (se quitan
#                    antes por Frisch-Waugh; R2 dentro de distrito).
# Lee      : data/processed/base_analitica.csv, results/tables/25_geo_distrito.csv
# Escribe  : results/tables/26_evalue.csv, 26_oster.csv, 26_sensibilidad.tex
#            (tab:sensitivity)
# Tarda    : menos de 1 minuto
# Correr   : Rscript R/26_sensibilidad.R   (desde la raíz del proyecto)
# =============================================================================

source("R/00_setup.R")
suppressMessages(library(fixest))
setFixest_nthreads(NUCLEOS)

b <- leer_base()
m22 <- b[en_muestra & anio >= 2022 & !is.na(gen_ia)]
m22 <- m22[complete.cases(m22[, c("ly", "gen_ia", "gen_repr", CTRL_22), with = FALSE])]
rhs <- paste(c("gen_ia", "gen_repr", CTRL_22), collapse = " + ")
f_largo <- as.formula(paste("ly ~", rhs, "| ubigeo + anio"))

wvar <- function(x, w) { m <- sum(w * x) / sum(w); sum(w * (x - m)^2) / sum(w) }

# ---------------------------------------------------------------------------
# Delta de Oster (fórmula exacta de psacalc) y beta ajustado con delta = 1
# ---------------------------------------------------------------------------
oster_delta <- function(beta, bo, ro, bt, rt, rm, syy, sxx, tx) {
  btb <- bt - beta; b0bt <- bo - bt
  num <- btb * (rt - ro) * syy * tx + btb * sxx * tx * b0bt^2 +
    2 * btb^2 * (tx * b0bt * sxx) + btb^3 * (tx * sxx - tx^2)
  den <- (rm - rt) * syy * b0bt * sxx + btb * (rm - rt) * syy * (sxx - tx) +
    btb^2 * (tx * b0bt * sxx) + btb^3 * (tx * sxx - tx^2)
  num / den
}
oster <- function(y, x, W, w, version, ponderado) {
  # y, x: vectores; W: matriz de controles (sin x); w: pesos (1 si no se pondera)
  ws <- w / mean(w)
  corta <- lm.wfit(cbind(1, x), y, ws)
  larga <- lm.wfit(cbind(1, x, W), y, ws)
  aux <- lm.wfit(cbind(1, W), x, ws)
  syy <- wvar(y, ws); sxx <- wvar(x, ws); tx <- wvar(aux$residuals, ws)
  r2 <- function(f) 1 - wvar(f$residuals, ws) / syy
  bo <- unname(corta$coefficients[2]); bt <- unname(larga$coefficients[2])
  ro <- r2(corta); rt <- r2(larga); rm <- min(1, 1.3 * rt)
  d0 <- oster_delta(0, bo, ro, bt, rt, rm, syy, sxx, tx)
  # beta con delta = 1: raíz de delta(beta) - 1 más cercana a bt (exacta) y la aproximación
  g <- function(be) oster_delta(be, bo, ro, bt, rt, rm, syy, sxx, tx) - 1
  rejilla <- seq(bt - 1, bt + 1, by = 0.0005); gv <- sapply(rejilla, g)
  cambio <- which(diff(sign(gv)) != 0 & is.finite(gv[-1]) & is.finite(gv[-length(gv)]))
  raices <- sapply(cambio, function(i) tryCatch(uniroot(g, rejilla[c(i, i + 1)], tol = 1e-12)$root, error = function(e) NA))
  raices <- raices[is.finite(raices)]
  # descarta polos (cambio de signo por denominador cero)
  raices <- raices[abs(sapply(raices, g)) < 1e-4]
  bexact <- if (length(raices)) raices[which.min(abs(raices - bt))] else NA_real_
  baprox <- bt - (bo - bt) * (rm - rt) / (rt - ro)
  data.table(version = version, ponderado = ponderado, n = length(y), b_corta = bo, r2_corta = ro,
             b_larga = bt, r2_larga = rt, r2max = rm, var_y = syy, var_x = sxx, var_x_resid = tx, delta_beta0 = d0,
             delta_aprox = bt * (rt - ro) / ((bo - bt) * (rm - rt)),
             b_ajustado_delta1 = bexact, b_ajustado_aprox = baprox)
}

res_o <- list()
for (pond in c(FALSE, TRUE)) {
  m <- if (pond) feols(f_largo, m22, weights = ~factor) else feols(f_largo, m22)
  d <- m22[obs(m)]
  w <- if (pond) d$factor else rep(1, nrow(d))
  # (A) efectos fijos como controles observados: se meten como variables indicadoras
  Xfe <- model.matrix(~ factor(ubigeo) + factor(anio), d)[, -1, drop = FALSE]
  Wc <- cbind(as.matrix(d[, c("gen_repr", CTRL_22), with = FALSE]), Xfe)
  oA <- oster(d$ly, d$gen_ia, Wc, w, "A: short = AI only", pond)
  # comprobación: el coeficiente largo debe ser el de fixest
  stopifnot(abs(oA$b_larga - coef(m)["gen_ia"]) < 1e-6)
  # (B) efectos fijos en ambas regresiones (Frisch-Waugh)
  dm <- demean(as.matrix(d[, c("ly", "gen_ia", "gen_repr", CTRL_22), with = FALSE]),
               f = d[, .(ubigeo, anio)], weights = w)
  oB <- oster(dm[, "ly"], dm[, "gen_ia"], dm[, c("gen_repr", CTRL_22)], w, "B: FE in both", pond)
  res_o[[length(res_o) + 1]] <- oA; res_o[[length(res_o) + 1]] <- oB
}
res_o <- rbindlist(res_o)
print(res_o)
fwrite(res_o, file.path(TAB, "26_oster.csv"))

# ---------------------------------------------------------------------------
# E-value
# ---------------------------------------------------------------------------
ev <- function(rr) { rr <- ifelse(rr < 1, 1 / rr, rr); rr + sqrt(rr * (rr - 1)) }
ev_lim <- function(rr_lo) ifelse(rr_lo <= 1, 1, ev(rr_lo))
sd_u <- sqrt(wvar(m22$ly, rep(1, nrow(m22)))); sd_w <- sqrt(wvar(m22$ly, m22$factor))

mu <- feols(f_largo, m22, cluster = ~upm_anio)
mw <- feols(f_largo, m22, weights = ~factor, cluster = ~upm_anio)
geo <- fread(file.path(TAB, "25_geo_distrito.csv"))
gsel <- function(met) geo[metodo == met & control_geo == "District" & recorte == "none" & estimando == "ATT"]
est <- rbind(
  data.table(estimador = "OLS, district FE", ponderado = FALSE, b = coef(mu)["gen_ia"], ee = se(mu)["gen_ia"], sd_y = sd_u),
  data.table(estimador = "OLS, district FE", ponderado = TRUE, b = coef(mw)["gen_ia"], ee = se(mw)["gen_ia"], sd_y = sd_w),
  data.table(estimador = "AIPW, district, ATT", ponderado = TRUE, b = gsel("AIPW")$b, ee = gsel("AIPW")$ee, sd_y = sd_w),
  data.table(estimador = "IPWRA, district, ATT", ponderado = TRUE, b = gsel("IPWRA")$b, ee = gsel("IPWRA")$ee, sd_y = sd_w))
est[, `:=`(efecto_pct = 100 * (exp(b) - 1), ic_inf_pct = 100 * (exp(b - 1.96 * ee) - 1),
           ic_sup_pct = 100 * (exp(b + 1.96 * ee) - 1),
           d = b / sd_y, rr_smd = exp(0.91 * b / sd_y), rr_smd_lo = exp(0.91 * (b - 1.96 * ee) / sd_y),
           rr_ratio = exp(b), rr_ratio_lo = exp(b - 1.96 * ee))]
est[, `:=`(e_smd = ev(rr_smd), e_smd_lo = ev_lim(rr_smd_lo), e_ratio = ev(rr_ratio), e_ratio_lo = ev_lim(rr_ratio_lo))]
print(est)
fwrite(est, file.path(TAB, "26_evalue.csv"))

# ---------------------------------------------------------------------------
# Tabla tab:sensitivity
# ---------------------------------------------------------------------------
f2 <- function(x) formatC(x, format = "f", digits = 2)
f1 <- function(x) formatC(x, format = "f", digits = 1)
f3 <- function(x) sub("^-", "$-$", formatC(x, format = "f", digits = 3))
pw <- function(p) ifelse(p, "Yes", "No")
L <- c("\\begin{table}[htbp]", "\\centering", "\\footnotesize", "\\begin{threeparttable}",
       "\\caption{Sensitivity of the AI yield differential to unobserved confounding, ENA 2022--2025}",
       "\\label{tab:sensitivity}",
       "\\begin{tabular}{llrrrrr}", "\\toprule",
       "\\multicolumn{7}{l}{(a) E-values} \\\\", "\\midrule",
       "Estimator & Wt. & \\% (95\\% CI) & \\multicolumn{2}{c}{E-value, SMD} & \\multicolumn{2}{c}{E-value, ratio} \\\\",
       "\\cmidrule(lr){4-5}\\cmidrule(l){6-7}",
       " & & & Estimate & CI limit & Estimate & CI limit \\\\", "\\midrule")
for (i in seq_len(nrow(est))) with(est[i], L <<- c(L, paste0(estimador, " & ", pw(ponderado), " & ", f1(efecto_pct),
  " (", f1(ic_inf_pct), "--", f1(ic_sup_pct), ") & ", f2(e_smd), " & ", f2(e_smd_lo), " & ", f2(e_ratio), " & ", f2(e_ratio_lo), " \\\\")))
L <- c(L, "\\midrule", "\\multicolumn{7}{l}{(b) Oster's $\\delta$ for the district fixed-effects regression, $R^2_{\\max}=1.3\\tilde R^2$} \\\\", "\\midrule",
       "Short regression & Wt. & $\\mathring\\beta$ ($\\mathring R^2$) & $\\tilde\\beta$ ($\\tilde R^2$) & $R^2_{\\max}$ & $\\delta$, $\\beta=0$ & $\\beta^{*}$, $\\delta=1$ \\\\", "\\midrule")
lab <- c("A: short = AI only" = "AI only", "B: FE in both" = "AI + FE")
for (i in seq_len(nrow(res_o))) with(res_o[i], L <<- c(L, paste0(lab[version], " & ", pw(ponderado), " & ", f3(b_corta), " (", f3(r2_corta), ") & ",
  f3(b_larga), " (", f3(r2_larga), ") & ", f3(r2max), " & ", f2(delta_beta0), " & ", f3(b_ajustado_delta1), " \\\\")))
L <- c(L, "\\bottomrule", "\\end{tabular}", "\\begin{tablenotes}[flushleft]\\footnotesize",
       paste0("\\item (a) E-value \\cite{vanderweele2017}: minimum strength of association, on the risk-ratio scale, that an unmeasured confounder would need with both AI use and yield, conditional on the covariates, to explain away the estimate (Estimate) or to move the confidence limit closest to the null to zero differential (CI limit). ",
              "SMD: approximation for continuous outcomes, RR $\\approx \\exp(0.91d)$ with $d$ the coefficient divided by the standard deviation of log yield (", f3(sd_u), " unweighted, ", f3(sd_w), " weighted). ",
              "Ratio: the ratio of geometric mean yields, $\\exp(b)$, treated as a risk ratio. ",
              "(b) Oster \\cite{oster2019}: $\\mathring\\beta$ and $\\mathring R^2$ from the short regression, $\\tilde\\beta$ and $\\tilde R^2$ from the full district fixed-effects model of Table~\\ref{tab:differential} (log points); $\\delta$ is the ratio of selection on unobservables to selection on observables that would make the AI coefficient zero, and $\\beta^{*}$ is the coefficient adjusted for $\\delta=1$. ",
              "Wt., weighted by the expansion factor. In the short regression AI + FE the district and round fixed effects are in both regressions and $R^2$ is the within-district $R^2$. Source: INEI, Encuesta Nacional Agropecuaria; authors' estimates."),
       "\\end{tablenotes}", "\\end{threeparttable}", "\\end{table}")
writeLines(L, file.path(TAB, "26_sensibilidad.tex"))
cat("Escrito:", file.path(TAB, "26_sensibilidad.tex"), "\n")
