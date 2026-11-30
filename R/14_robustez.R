# =============================================================================
# 14_robustez.R  Pruebas de robustez y sesgo de supervivencia
# -----------------------------------------------------------------------------
# Qué hace : (a) modelo "alguna técnica" con todas las rondas 2015-2025, y sin
#                2019 (ronda con otra distribución de producción) y sin 2021
#                (cuestionario recortado: no pregunta genética, así que no
#                entra a ningún modelo de adopción; se deja constancia);
#            (b) quiebre de diseño 2023: el modelo de IA y la curva
#                recientes/antiguos en 2022 frente a 2023-2025, y la
#                interacción IA x 2023+;
#            (c) recortes alternativos del rendimiento (5-95 por ronda y el
#                recorte global 1-99 sobre todas las rondas), y controles ampliados (años en
#                la actividad, superficie, pasto cultivado, reproductores
#                hembras mejoradas);
#            (d) heterogeneidad por altitud solo con altitud medida en el
#                punto (2023-2025, sin la mediana distrital de 2022);
#            (e) sesgo de supervivencia: cohortes sintéticas de adopción de IA.
#                La ENA pregunta si hoy aplica la técnica y hace cuántos años;
#                quien la abandonó responde "no" y desaparece de las cohortes.
#                Si una cohorte de adopción (año de la ronda menos años desde
#                la adopción) pesa menos en rondas posteriores, hubo abandono
#                o salida de la lechería.
#            (f) diagnóstico de la ronda 2019: mínimo de producción y
#                proporción bajo 360 litros, contra 2018 y 2021.
# Lee      : data/processed/base_analitica.csv
# Escribe  : results/tables/14_robustez.csv/.tex, 14_cohortes.csv/.tex,
#            14_diagnostico_2019.csv
# Tarda    : alrededor de 2 minutos
# =============================================================================

source("R/00_setup.R")
suppressMessages({library(fixest); library(survey)})
options(survey.lonely.psu = "adjust")
setFixest_nthreads(NUCLEOS)

b <- leer_base()
ctrl22 <- paste(CTRL_22, collapse = " + ")
ctrl15 <- paste(CTRL_15, collapse = " + ")
fe <- function(f, dt, w = TRUE) if (w) feols(f, dt, weights = ~factor, cluster = ~upm_anio) else feols(f, dt, cluster = ~upm_anio)
out <- list()

# (a) Serie larga con "alguna técnica" y los controles comunes a todas las rondas
pool <- b[en_muestra & !is.na(gen_any) & anio >= 2015]
pool <- pool[complete.cases(pool[, c("ly", "gen_any", CTRL_15), with = FALSE])]
fa <- as.formula(paste("ly ~ gen_any +", ctrl15, "| ubigeo + anio"))
out$a1 <- tidy_mod(fe(fa, pool), "Any technique 2015-2025 (no 2021: not asked)", "gen_any")
out$a2 <- tidy_mod(fe(fa, pool[anio != 2019]), "Any technique 2015-2025 without 2019", "gen_any")
out$a3 <- tidy_mod(fe(fa, pool[anio %in% 2015:2018]), "Any technique 2015-2018 (without 2019)", "gen_any")
out$a4 <- tidy_mod(fe(fa, pool[anio >= 2022]), "Any technique 2022-2025, common controls", "gen_any")
# Cambio de la pregunta: en 2015-2019 una sola pregunta (incluye selección y
# cruzamiento); desde 2022 tres técnicas. Interacción con el periodo:
pool[, post22 := as.integer(anio >= 2022)]
fi <- as.formula(paste("ly ~ gen_any + gen_any:post22 +", ctrl15, "| ubigeo + anio"))
out$a5 <- tidy_mod(fe(fi, pool), "Any technique x 2022+ (question change)", "gen_any")

# (b) Quiebre de diseño en 2023
m <- b[en_muestra & anio >= 2022 & !is.na(gen_ia)]
m <- m[complete.cases(m[, c("ly", "gen_ia", "gen_repr", CTRL_22), with = FALSE])]
fb <- as.formula(paste("ly ~ gen_ia + gen_repr +", ctrl22, "| ubigeo + anio"))
out$b1 <- tidy_mod(fe(fb, m[anio == 2022]), "AI & sires, 2022 only (old design)", "gen_ia|gen_repr")
out$b2 <- tidy_mod(fe(fb, m[anio >= 2023]), "AI & sires, 2023-2025 (new design)", "gen_ia|gen_repr")
m[, post23 := as.integer(anio >= 2023)]
fb2 <- as.formula(paste("ly ~ gen_ia + gen_ia:post23 + gen_repr + gen_repr:post23 +", ctrl22, "| ubigeo + anio"))
out$b3 <- tidy_mod(fe(fb2, m), "AI & sires x 2023+ (design break)", "gen_ia|gen_repr")
ai <- m[gen_ia == 1 & !is.na(ia_antiguo)]
fo <- as.formula(paste("ly ~ ia_antiguo + gen_repr +", ctrl22, "| depto_cod + anio"))
out$b4 <- tidy_mod(fe(fo, ai[anio == 2022]), "Old vs recent AI, 2022 only, dept FE", "ia_antiguo")
out$b5 <- tidy_mod(fe(fo, ai[anio >= 2023]), "Old vs recent AI, 2023-2025, dept FE", "ia_antiguo")
for (y in 2022:2025) out[[paste0("b6_", y)]] <- tidy_mod(fe(fb, m[anio == y]), paste("AI & sires, round", y), "gen_ia|gen_repr")

# (c) Recortes y controles alternativos
bb <- b[en_diseno & anio >= 2022 & !is.na(gen_ia) & !is.na(rend) & rend > 0]
bb[, `:=`(q05 = quantile(rend, 0.05), q95 = quantile(rend, 0.95)), by = anio]
c5 <- bb[rend >= q05 & rend <= q95][, ly := log(rend)]
c5 <- c5[complete.cases(c5[, c("ly", "gen_ia", "gen_repr", CTRL_22), with = FALSE])]
out$c1 <- tidy_mod(fe(fb, c5), "Trim 5-95 within round", "gen_ia|gen_repr")
lim <- b[!is.na(rend), quantile(rend, c(0.01, 0.99))]   # recorte global, todas las rondas juntas
cg <- bb[rend >= lim[1] & rend <= lim[2]][, ly := log(rend)]
cg <- cg[complete.cases(cg[, c("ly", "gen_ia", "gen_repr", CTRL_22), with = FALSE])]
out$c2 <- tidy_mod(fe(fb, cg), "Global 1-99 trim (pooled rounds)", "gen_ia|gen_repr")
out$c3 <- tidy_mod(fe(fb, m, w = FALSE), "Unweighted (reference)", "gen_ia|gen_repr")
m[, `:=`(l_exper = log1p(exper), l_sup = log1p(sup_ha))]
ext <- m[complete.cases(m[, .(l_exper, l_sup, pasto_cult, hembra_mejor)])]
fc <- as.formula(paste("ly ~ gen_ia + gen_repr +", ctrl22, "+ l_exper + l_sup + pasto_cult + hembra_mejor | ubigeo + anio"))
out$c4 <- tidy_mod(fe(fc, ext), "Extended controls (experience, land, sown pasture, improved females)", "gen_ia|gen_repr")
fcv <- as.formula(paste("ly ~ gen_ia + gen_repr +", ctrl22, "| ubigeo + anio"))
out$c5 <- tidy_mod(fe(as.formula(paste("ly ~ gen_ia + gen_repr + l_vacas +", ctrl22, "| ubigeo + anio")), m), "Adding log cows milked", "gen_ia|gen_repr")

# Clima del periodo de referencia (teledetección por distrito y ronda): varía
# entre rondas dentro del distrito, así que no lo absorbe el efecto fijo
if ("ndvi_seco" %in% names(m) && sum(!is.na(m$ndvi_seco)) > 1000) {
  fcl <- as.formula(paste("ly ~ gen_ia + gen_repr +", ctrl22, "+ ndvi_seco + heladas | ubigeo + anio"))
  out$c6 <- tidy_mod(fe(fcl, m[!is.na(ndvi_seco) & !is.na(heladas)]), "Adding dry-season NDVI and frost days (district)", "gen_ia|gen_repr|ndvi_seco|heladas")
}

# (d) Altitud solo medida en el punto (2023-2025)
mp <- m[alt_fuente %in% c("INEI punto", "SRTM punto")]
fd <- as.formula(paste("ly ~ i(alt_banda, gen_ia) + i(alt_banda, gen_repr) + i(alt_banda) +", ctrl22, "| ubigeo + anio"))
out$d1 <- tidy_mod(fe(fd, mp), "Altitude bands, point altitude only (2023-2025)", ":gen_ia|:gen_repr")

rob <- rbindlist(out, fill = TRUE)
fwrite(rob, file.path(TAB, "14_robustez.csv"))
print(rob[, .(modelo, termino, b = round(b, 3), ee = round(ee, 3), p = signif(p, 2), pct = round(efecto_pct, 1), n)])

etq <- c(gen_ia = "AI", gen_repr = "Improved sires", gen_any = "Any technique", ia_antiguo = "Old vs recent AI",
         `gen_any:post22` = "Any technique x 2022+", `gen_ia:post23` = "AI x 2023+", `gen_repr:post23` = "Sires x 2023+",
         `post23:gen_ia` = "AI x 2023+", `post23:gen_repr` = "Sires x 2023+",  # fixest puede invertir el orden de la interacción
         ndvi_seco = "Dry-season NDVI", heladas = "Frost days (per year)")
rt <- rob[!grepl("alt_banda", termino)]
rt[, Term := fifelse(termino %in% names(etq), etq[termino], termino)]
escribir_tex(rt[, .(Specification = modelo, Term, Coefficient = celda(b, ee, p), `Effect (%)` = fmt(efecto_pct, 1), N = format(n, big.mark = ","))],
             file.path(TAB, "14_robustez.tex"),
             caption = "Robustness checks (dependent variable: log litres per cow per year)",
             label = "tab:robustness",
             notas = "District and year FE and controls as in Table \\ref{tab:differential} unless stated; weighted by the expansion factor except where noted. The 2021 round did not ask about genetic improvement and therefore never enters the adoption models. SE clustered by PSU within round.",
             alinear = "llrrr")

# (e) Cohortes sintéticas de adopción de IA
cz <- b[en_diseno & anio >= 2022 & !is.na(gen_ia)]
cz[, cohorte := fifelse(gen_ia == 1 & !is.na(ia_anios), anio - ia_anios, NA_real_)]
cz[, coh_g := cut(cohorte, c(-Inf, 2009, 2014, 2017, 2019, 2021, 2023, Inf),
                  labels = c("before 2010", "2010-2014", "2015-2017", "2018-2019", "2020-2021", "2022-2023", "2024-2025"))]
dsz <- svydesign(ids = ~upm_anio, strata = ~estrato_anio, weights = ~factor, data = cz, nest = TRUE)
coh <- rbindlist(lapply(levels(cz$coh_g), function(k) {
  cz[, ind := as.numeric(coh_g %in% k)]
  dsz <- update(dsz, ind = cz$ind)
  r <- svyby(~ind, ~anio, dsz, svytotal)
  s <- svyby(~ind, ~anio, dsz, svymean)
  data.table(cohorte = k, anio = r$anio, productores = r$ind, ee_productores = r$se,
             pct_productores_leche = 100 * s$ind, ee_pct = 100 * s$se, n = cz[ind == 1, .N, by = anio][match(r$anio, anio)]$N)
}))
fwrite(coh, file.path(TAB, "14_cohortes.csv"))
print(dcast(coh, cohorte ~ anio, value.var = "pct_productores_leche"))
ct <- dcast(coh, cohorte ~ anio, value.var = c("pct_productores_leche"))
ce <- dcast(coh, cohorte ~ anio, value.var = c("ee_pct"))
tt <- data.table(`Adoption cohort` = ct$cohorte)
for (y in as.character(2022:2025)) tt[[y]] <- ifelse(is.na(ct[[y]]) | ct[[y]] == 0, "", paste0(fmt(ct[[y]], 2), "|||(", fmt(ce[[y]], 2), ")"))
tt <- tt[match(c("before 2010", "2010-2014", "2015-2017", "2018-2019", "2020-2021", "2022-2023", "2024-2025"), `Adoption cohort`)]
escribir_tex(tt, file.path(TAB, "14_cohortes.tex"),
             caption = "Synthetic adoption cohorts of artificial insemination: share of milk producers (\\%) by round",
             label = "tab:cohorts",
             notas = "Cohort = survey year minus reported years since adoption, among producers who currently apply AI. Design-based shares of all cow-milk producers (natural persons), SE in parentheses. A cohort whose share falls in later rounds signals abandonment of the technique or exit from dairying; reported years are heaped at 5, 10, 15 and 20, so cohorts are grouped.",
             alinear = "lrrrr")

# (f) Ronda 2019: ¿periodo de referencia o filtro de captura?
dg <- b[anio %in% c(2017, 2018, 2019, 2021, 2022) & !is.na(prod_l)]
diag <- dg[, .(n = .N, min_litros = min(prod_l), p05 = quantile(prod_l, 0.05), p25 = quantile(prod_l, 0.25),
               pct_bajo_360 = round(100 * mean(prod_l < 360), 2), pct_360_o_menos = round(100 * mean(prod_l <= 360), 2),
               vacas_mediana = as.numeric(median(vacas, na.rm = TRUE)), rend_mediana = median(rend, na.rm = TRUE)), by = anio][order(anio)]
fwrite(diag, file.path(TAB, "14_diagnostico_2019.csv"))
print(diag)
guardar_sesion("14_robustez")
