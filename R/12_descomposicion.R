# =============================================================================
# 12_descomposicion.R  ¿Qué explica la brecha entre el decil superior y la mediana?
# -----------------------------------------------------------------------------
# Qué hace : (a) Oaxaca-Blinder con coeficientes comunes (de la muestra
#                completa): la brecha de log-rendimiento entre los productores
#                del decil superior de su ronda y los de la banda mediana
#                (percentiles 45-55) se reparte en diferencias de dotación
#                por bloque: genética, alimentación, manejo, servicios, hato y
#                territorio (departamento, región natural, altitud y ronda).
#                Es una contabilidad de la brecha, no un efecto causal: los
#                grupos se definen por el resultado, y por eso los
#                coeficientes vienen de la muestra completa y no de cada grupo.
#            (b) Regresión RIF (Firpo, Fortin y Lemieux, 2009) en los
#                percentiles 50 y 90: efecto parcial incondicional de cada
#                práctica sobre la mediana y sobre el decil superior.
#            Errores de (a) por bootstrap de UPM (B = 200); de (b) agrupados
#            por UPM sin corregir la estimación de la densidad.
# Lee      : data/processed/base_analitica.csv
# Escribe  : results/tables/12_descomposicion.csv/.tex, 12_rif.csv/.tex
# Tarda    : unos 3 minutos
# =============================================================================

source("R/00_setup.R")
suppressMessages(library(fixest))
B <- 200

b <- leer_base()
m <- b[en_muestra & anio >= 2022 & !is.na(gen_ia) & !is.na(alt_banda) & !is.na(region)]
xs <- c("gen_ia", "gen_repr", "gen_emb", "forraje", "balanceado", "sales", "pasto_cult",
        "ordeno", "registros", "rotacion", "vacunas", "asist_tec", "asociado", "credito", "l_hato")
m <- m[complete.cases(m[, c("ly", xs), with = FALSE])]
bloque <- c(gen_ia = "Genetics", gen_repr = "Genetics", gen_emb = "Genetics",
            forraje = "Feeding", balanceado = "Feeding", sales = "Feeding", pasto_cult = "Feeding",
            ordeno = "Management", registros = "Management", rotacion = "Management", vacunas = "Management",
            asist_tec = "Services", asociado = "Services", credito = "Services", l_hato = "Herd size")

wq <- function(x, w, p) { o <- order(x); cw <- cumsum(w[o]) / sum(w); x[o][which(cw >= p)[1]] }

ob <- function(dd) {
  dd <- copy(dd)
  dd[, `:=`(q90 = wq(ly, factor, 0.90), q45 = wq(ly, factor, 0.45), q55 = wq(ly, factor, 0.55)), by = anio]
  dd[, grupo := fifelse(ly >= q90, "top", fifelse(ly >= q45 & ly <= q55, "med", NA_character_))]
  X <- model.matrix(as.formula(paste("~", paste(xs, collapse = " + "),
                                     "+ factor(depto_cod) + factor(region) + alt_banda + factor(anio)")), dd)
  beta <- lm.wfit(X, dd$ly, dd$factor)$coefficients; beta[is.na(beta)] <- 0
  top <- dd$grupo %in% "top"; med <- dd$grupo %in% "med"
  dx <- colSums(X[top, , drop = FALSE] * dd$factor[top]) / sum(dd$factor[top]) -
        colSums(X[med, , drop = FALSE] * dd$factor[med]) / sum(dd$factor[med])
  contrib <- dx * beta
  blq <- ifelse(names(contrib) %in% names(bloque), bloque[names(contrib)], "Territory and round")
  blq[names(contrib) == "(Intercept)"] <- "drop"
  out <- tapply(contrib[blq != "drop"], blq[blq != "drop"], sum)
  gap <- weighted.mean(dd$ly[top], dd$factor[top]) - weighted.mean(dd$ly[med], dd$factor[med])
  c(gap = gap, out, Unexplained = gap - sum(out), gen_ia = unname(contrib["gen_ia"]), gen_repr = unname(contrib["gen_repr"]))
}
est <- ob(m)
bt <- boot_upm(m, ob, B = B)
dec <- data.table(componente = names(est), b = est, ee = apply(bt, 2, sd), B = nrow(bt), n = nrow(m))
dec[, pct_brecha := 100 * b / est[["gap"]]]
dec[, ee_pct := 100 * apply(bt / bt[, "gap"], 2, sd)]
fwrite(dec, file.path(TAB, "12_descomposicion.csv"))
print(dec)

orden <- c("gap", "Genetics", "gen_ia", "gen_repr", "Feeding", "Management", "Services", "Herd size", "Territory and round", "Unexplained")
etq <- c(gap = "Gap in log yield (top decile minus median band)", Genetics = "Genetics (AI, sires, embryos)",
         gen_ia = "\\quad of which artificial insemination", gen_repr = "\\quad of which improved sires",
         Feeding = "Feeding (forage, concentrate, minerals, sown pasture)", Management = "Management (milking, records, rotation, vaccines)",
         Services = "Services (technical assistance, association, credit)", `Herd size` = "Herd size",
         `Territory and round` = "Territory (department, region, altitude) and round", Unexplained = "Unexplained (coefficients and residual)")
tx <- dec[match(orden, componente), .(Component = etq[componente], `Log points` = paste0(fmt(b, 3), "|||(", fmt(ee, 3), ")"),
                                      `Share of gap (%)` = paste0(fmt(pct_brecha, 1), "|||(", fmt(ee_pct, 1), ")"))]
escribir_tex(tx, file.path(TAB, "12_descomposicion.tex"),
             caption = "Accounting for the yield gap between the top decile and the median, ENA 2022--2025",
             label = "tab:decomposition",
             notas = paste0("Top decile and median band (45th--55th percentile) defined within round with the expansion factor. Endowment differences valued at pooled weighted OLS coefficients ",
                            "(department, natural region, altitude band and round dummies included). The residual row collects what the covariates do not account for. Bootstrap SE in parentheses (",
                            nrow(bt), " PSU-cluster replications). n = ", format(nrow(m), big.mark = ","), "."),
             escapar = FALSE)

# -----------------------------------------------------------------------------
# (b) RIF en los percentiles 50 y 90
# -----------------------------------------------------------------------------
rif <- function(y, w, tau) {
  q <- wq(y, w, tau)
  dens <- density(y, weights = w / sum(w), n = 1024)
  fq <- approx(dens$x, dens$y, xout = q)$y
  q + (tau - as.numeric(y <= q)) / fq
}
m[, rif50 := rif(ly, factor, 0.5)]
m[, rif90 := rif(ly, factor, 0.9)]
fr <- function(v) as.formula(paste(v, "~", paste(xs, collapse = " + "), "+ factor(region) + alt_banda | depto_cod + anio"))
r50 <- feols(fr("rif50"), m, weights = ~factor, cluster = ~upm_anio)
r90 <- feols(fr("rif90"), m, weights = ~factor, cluster = ~upm_anio)
rt <- rbind(tidy_mod(r50, "RIF q50")[termino %in% xs], tidy_mod(r90, "RIF q90")[termino %in% xs])
fwrite(rt, file.path(TAB, "12_rif.csv"))
rt[, cel := celda(b, ee, p)]
tr <- dcast(rt, termino ~ modelo, value.var = "cel")[match(xs, termino)]
etx <- c(gen_ia = "Artificial insemination", gen_repr = "Improved sires", gen_emb = "Embryo transfer",
         forraje = "Stores forage", balanceado = "Concentrate feed", sales = "Mineral supplements", pasto_cult = "Sown pasture",
         ordeno = "Good milking practices", registros = "Production records", rotacion = "Paddock rotation", vacunas = "Vaccinates",
         asist_tec = "Technical assistance", asociado = "Association member", credito = "Obtained credit", l_hato = "log cattle head")
tr[, termino := etx[termino]]
setnames(tr, c("", "Median (q50)", "Top decile (q90)"))
escribir_tex(tr, file.path(TAB, "12_rif.tex"),
             caption = "Unconditional quantile (RIF) regressions of log yield at the median and the 90th percentile, ENA 2022--2025",
             label = "tab:rif",
             notas = "Recentred influence function regressions (Firpo, Fortin and Lemieux, 2009), weighted by the expansion factor, with natural region, altitude band, department and year controls. SE clustered by PSU within round, not corrected for the density estimate.",
             escapar = TRUE)
print(rt[termino %in% c("gen_ia", "gen_repr", "forraje", "balanceado"), .(modelo, termino, b = round(b, 3), ee = round(ee, 3))])
guardar_sesion("12_descomposicion")
