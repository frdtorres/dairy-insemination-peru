# =============================================================================
# 23_tablas_doble_columna.R  Tablas LaTeX para la revista a dos columnas
# -----------------------------------------------------------------------------
# Qué hace : reescribe las tablas .tex del manuscrito desde los CSV ya estimados
#            (no reestima nada) con el formato de elsarticle 5p a dos columnas:
#            - angostas (hasta una columna, 252 pt = 89 mm): entorno table[t];
#            - anchas (hasta el ancho del texto, 522 pt = 184 mm): table*[t];
#            - \footnotesize, booktabs, threeparttable con notas de 1-2 líneas;
#            - mismo número de decimales por columna, separador de miles;
#            - ninguna pasa de media página de alto (341 pt): si la tabla
#              completa es más larga, <nombre>.tex es la versión resumida y
#              <nombre>_completa.tex la completa para el apéndice.
#            Mantiene las etiquetas \label que ya tenían las tablas.
#            Corre después de los scripts de estimación (08 a 18), que siguen
#            escribiendo su versión de una columna; este script la reemplaza.
# Lee      : results/tables/*.csv
# Escribe  : results/tables/*.tex (y *_completa.tex cuando hace falta)
# Tarda    : instantáneo
# =============================================================================

source("R/00_setup.R")

FUENTE_TXT <- "Source: INEI, ENA; authors' estimates."

# ---- Formato -----------------------------------------------------------------
# Números con separador de miles y signo menos tipográfico
f <- function(x, d = 3) {
  s <- mapply(function(v, k) formatC(v, format = "f", digits = k, big.mark = ","), x, rep_len(d, length(x)),
              USE.NAMES = FALSE)
  s <- sub("^-", "$-$", s)
  s[is.na(x)] <- ""
  s
}
fe <- function(x, d = 3) ifelse(is.na(x), "", paste0("(", f(x, d), ")"))
fci <- function(lo, hi, d = 1) paste0("[", f(lo, d), ", ", f(hi, d), "]")
fn <- function(x) formatC(x, format = "d", big.mark = ",")
# Celda de dos líneas: valor arriba, error estándar (u otro) abajo
c2 <- function(a, b) paste0(a, "|||", b)

# Escribe la tabla. dt: data.frame de celdas ya en TeX; cada celda puede traer
# "arriba|||abajo" (segunda línea). cab: líneas de encabezado en TeX (ya con
# \\ y \cmidrule). ancho: "una" (table) o "doble" (table*).
escribir_tabla <- function(dt, archivo, caption, label, notas, cab, alinear,
                           ancho = c("una", "doble"), sep = "4pt", primera_fila = NULL) {
  ancho <- match.arg(ancho)
  entorno <- if (ancho == "una") "table" else "table*"
  dt <- as.data.frame(dt)
  filas <- unlist(lapply(seq_len(nrow(dt)), function(k) {
    r <- unlist(dt[k, ], use.names = FALSE)
    r[is.na(r)] <- ""
    if (startsWith(r[1], "\\GRUPO ")) {
      return(paste0("\\multicolumn{", ncol(dt), "}{@{}l}{\\textit{", sub("^\\\\GRUPO ", "", r[1]), "}} \\\\"))
    }
    partes <- strsplit(r, "|||", fixed = TRUE)
    a <- vapply(partes, function(p) if (length(p)) p[1] else "", "")
    b <- vapply(partes, function(p) if (length(p) > 1) p[2] else "", "")
    out <- paste(paste(a, collapse = " & "), "\\\\")
    if (any(b != "")) out <- c(out, paste(paste(b, collapse = " & "), "\\\\[1pt]"))
    out
  }))
  txt <- c(paste0("\\begin{", entorno, "}[t]"), "\\centering", "\\footnotesize",
           paste0("\\setlength{\\tabcolsep}{", sep, "}"), "\\begin{threeparttable}",
           paste0("\\caption{", caption, "}"), paste0("\\label{", label, "}"),
           paste0("\\begin{tabular}{", alinear, "}"), "\\toprule", cab, "\\midrule",
           filas, "\\bottomrule", "\\end{tabular}",
           "\\begin{tablenotes}[flushleft]\\footnotesize",
           paste0("\\item ", notas, " ", FUENTE_TXT), "\\end{tablenotes}",
           "\\end{threeparttable}", paste0("\\end{", entorno, "}"))
  writeLines(txt, file.path(TAB, archivo), useBytes = TRUE)
  invisible(archivo)
}
r <- function(x) fread(file.path(TAB, x))

# =============================================================================
# 08_descriptivos: medias por adopción de IA (una columna)
# =============================================================================
# Tabla de variables con unidades distintas: el error estándar va entre
# paréntesis en la misma celda para que quepa en media página. Las
# proporciones pasan a porcentaje con un decimal; los conteos con un decimal;
# rendimiento, altitud y precio (céntimos) sin decimales.
de <- r("08_descriptivos.csv")
etq_de <- c(rend_r = "Milk yield (L cow$^{-1}$ yr$^{-1}$)", vacas = "Cows milked (head)",
            hato = "Cattle (head)", gen_repr = "Improved sires (\\%)", forraje = "Stores forage (\\%)",
            balanceado = "Concentrate feed (\\%)", sales = "Mineral supplements (\\%)",
            ordeno = "Good milking practices (\\%)", registros = "Production records (\\%)",
            rotacion = "Paddock rotation (\\%)", vacunas = "Vaccinates (\\%)",
            asist_tec = "Technical assistance (\\%)", asociado = "Association member (\\%)",
            credito = "Obtained credit (\\%)", altitud = "Altitude (m)",
            precio_lt = "Milk price (S/ cents L$^{-1}$)")
de[, esc := fcase(var %in% c("vacas", "hato"), 1, var %in% c("rend_r", "altitud"), 1,
                  var == "precio_lt", 100, default = 100)]
de[, dec := fcase(var %in% c("rend_r", "altitud", "precio_lt"), 0, default = 1)]
de[, `:=`(No = paste0(f(no_ai * esc, dec), " (", f(se_no_ai * esc, dec), ")"),
          Si = paste0(f(ai * esc, dec), " (", f(se_ai * esc, dec), ")"),
          p = fifelse(p_diff < 0.001, "$<$0.001", f(p_diff, 3)))]
t08 <- de[match(names(etq_de), var), .(etq_de[var], No, Si, p)]
escribir_tabla(t08, "08_descriptivos.tex",
  caption = "Producer characteristics by adoption of artificial insemination (AI), ENA 2022--2025",
  label = "tab:descriptives",
  cab = "Variable & No AI & AI & $p$ \\\\",
  alinear = "lrrr",
  notas = paste("Design-based means (SE); assistance in the last 3 years, credit in the last 12 months;",
                "$p$: design-based test of equal means. n = 28,370."))

# =============================================================================
# 09_diferencial: diferencial condicional (ancha). Resumida + completa
# =============================================================================
d9 <- r("09_diferencial.csv")
ord9 <- c("(1) AI & sires, FE", "(2) AI & sires, FE weighted", "(3) AI & sires, survey design, dept FE",
          "(4) Any technique, FE", "(5) Any technique, FE weighted",
          "(6) Any technique 2015-19, FE", "(7) Any technique 2015-19, FE weighted")
etq9 <- c(gen_ia = "Artificial insemination", gen_repr = "Improved sires", gen_any = "Any genetic technique",
          l_hato = "Cattle (log head)", forraje = "Stores forage", balanceado = "Concentrate feed",
          sales = "Mineral supplements", ordeno = "Good milking practices", registros = "Production records",
          rotacion = "Paddock rotation", vacunas = "Vaccinates", asist_tec = "Technical assistance",
          asociado = "Association member", credito = "Obtained credit")
tabla9 <- function(terminos) {
  x <- d9[termino %in% terminos]
  x[, cel := c2(f(b), fe(ee))]
  w <- dcast(x, termino ~ factor(modelo, levels = ord9), value.var = "cel", drop = FALSE)
  w <- w[match(terminos, termino)][!is.na(termino)]
  w[, termino := etq9[termino]]
  w
}
pie9 <- function(w, controles) {
  nn <- d9[, .(n = n[1]), by = modelo][match(ord9, modelo), n]
  extra <- list(c("Observations", fn(nn)),
                c("Weighted", "No", "Yes", "Design", "No", "Yes", "No", "Yes"),
                c("Fixed effects", "D, Y", "D, Y", "Dp, R, Y", "D, Y", "D, Y", "D, Y", "D, Y"),
                c("Rounds", rep("2022--25", 5), rep("2015--19", 2)))
  if (controles) extra <- c(list(c("Controls", rep("Yes", 7))), extra)
  rbind(w, rbindlist(lapply(extra, function(v) as.data.table(as.list(setNames(v, names(w)))))), use.names = FALSE)
}
cab9 <- " & (1) & (2) & (3) & (4) & (5) & (6) & (7) \\\\"
nota9 <- paste("Dependent variable: log litres per cow per year (log points, SE clustered by PSU within round).",
               "D = district, Dp = department, R = natural region, Y = year; (3) full survey design;",
               "(6)--(7) single genetic question, no data on concentrate, milking or records.")
escribir_tabla(pie9(tabla9(c("gen_ia", "gen_repr", "gen_any")), TRUE), "09_diferencial.tex",
  caption = "Conditional yield differential associated with genetic improvement",
  label = "tab:differential", cab = cab9, alinear = "lrrrrrrr", ancho = "doble",
  notas = paste(nota9, "Controls listed in Table \\ref{tab:differential-full}."))
escribir_tabla(pie9(tabla9(names(etq9)), FALSE), "09_diferencial_completa.tex",
  caption = "Conditional yield differential associated with genetic improvement: all coefficients",
  label = "tab:differential-full", cab = cab9, alinear = "lrrrrrrr", ancho = "doble", notas = nota9)

# =============================================================================
# 10_aipw: doblemente robustos (una columna)
# =============================================================================
a10 <- r("10_aipw.csv")
etq10 <- c(aipw_att = "AIPW, ATT", ipwra_att = "IPWRA, ATT", aipw_ate = "AIPW, ATE", ipwra_ate = "IPWRA, ATE")
a10 <- a10[match(names(etq10), estimador)]
t10a <- a10[, .(etq10[estimador], c2(f(b), fe(ee)), f(efecto_pct, 1), fci(ic_inf_pct, ic_sup_pct))]
escribir_tabla(t10a, "10_aipw.tex",
  caption = "Doubly robust estimates of the yield differential associated with artificial insemination, ENA 2022--2025",
  label = "tab:aipw",
  cab = "Estimator & Log points & Effect (\\%) & 95\\% CI (\\%) \\\\", alinear = "lrrr",
  notas = paste("ATT/ATE: average differential on adopters/all producers; logit propensity trimmed to [0.01, 0.99];",
                "SE from 200 PSU-cluster bootstrap replications. n = 28,334; adopters = 3,722."))

# =============================================================================
# 10_antiguos_recientes: antiguos vs recientes entre adoptantes (una columna)
# =============================================================================
o10 <- r("10_antiguos_recientes.csv")
o10[, tec := fifelse(termino == "ia_antiguo", "Artificial insemination", "Improved sires")]
o10[, esp := fcase(grepl("district FE, weighted", modelo), "District FE, weighted",
                   grepl("district FE", modelo), "District FE",
                   grepl("department FE, weighted", modelo), "Department FE, weighted",
                   default = "Department FE")]
t10o <- rbindlist(lapply(c("Artificial insemination", "Improved sires"), function(k) rbind(
  data.table(a = paste("\\GRUPO", k), b = "", c = "", d = ""),
  o10[tec == k, .(a = paste0("\\quad ", esp), b = c2(f(b), fe(ee)), c = f(efecto_pct, 1), d = fn(n))])))
escribir_tabla(t10o, "10_antiguos_recientes.tex",
  caption = "Old ($\\geq$3 years) versus recent (0--2 years) adopters: yield differential among adopters, ENA 2022--2025",
  label = "tab:oldrecent",
  cab = "Specification & Log points & Effect (\\%) & N \\\\", alinear = "lrrr",
  notas = paste("Adopters with reported years of use; year FE, controls of Table \\ref{tab:differential}",
                "and the other technique; weighted by the expansion factor where stated."))

# =============================================================================
# 10_tramos: curva de maduración (ancha)
# =============================================================================
t10 <- r("10_tramos.csv"); g10 <- r("10_gps_tramos.csv"); m18 <- r("18_ml_tramos.csv")
ord_t <- c("0-2", "3-5", "6-10", "11+")
cel_t <- function(dt) dt[match(ord_t, tramo), c2(f(b), fe(ee))]
n_t <- function(k) t10[tec == k & grepl("weighted", modelo)][match(ord_t, tramo), fn(n_tramo)]
t10t <- data.table(a = sub("-", "--", ord_t),
                   b = cel_t(t10[modelo == "AI, FE"]), c = cel_t(t10[modelo == "AI, FE weighted"]),
                   d = cel_t(g10), e = cel_t(m18),
                   g = cel_t(t10[modelo == "Improved sires, FE"]), h = cel_t(t10[modelo == "Improved sires, FE weighted"]),
                   i = n_t("AI"), j = n_t("Improved sires"))
escribir_tabla(t10t, "10_tramos.tex",
  caption = "Maturation curve: yield differential by years of use relative to non-adopters, ENA 2022--2025 (log points)",
  label = "tab:maturation",
  cab = c(" & \\multicolumn{4}{c}{Artificial insemination} & \\multicolumn{2}{c}{Improved sires} & \\multicolumn{2}{c}{Adopters (n)} \\\\",
          "\\cmidrule(lr){2-5}\\cmidrule(lr){6-7}\\cmidrule(l){8-9}",
          "Years of use & FE & Weighted FE & GPS & Causal forest & FE & Weighted FE & AI & Sires \\\\"),
  alinear = "lrrrrrrrr", ancho = "doble",
  notas = paste("FE: district and year fixed effects, SE clustered by PSU; GPS: generalized propensity score weights",
                "with regression adjustment, 200 bootstrap replications; causal forest: ATT per bin."))

# =============================================================================
# 11_heterogeneidad: pendientes por grupo (una columna)
# =============================================================================
h11 <- r("11_heterogeneidad.csv")
etq_g <- c(`<2300 m` = "$<$2,300 m", `2300-3500 m` = "2,300--3,500 m", `>3500 m` = "$>$3,500 m",
           `1-3 head` = "1--3 head", `4-10 head` = "4--10 head", `>10 head` = "$>$10 head",
           `No stored forage` = "No stored forage", `Stores forage` = "Stores forage",
           Coast = "Coast", Highlands = "Highlands", Amazon = "Amazon", Puno = "Puno",
           `Rest of Peru` = "Rest of Peru")
dims11 <- list(Altitude = c("<2300 m", "2300-3500 m", ">3500 m"),
               `Stored forage` = c("No stored forage", "Stores forage"),
               Puno = c("Puno", "Rest of Peru"))
cel_h <- function(g, tec, pond) h11[grupo == g & tecnica == tec & ponderado == pond, c2(f(b), fe(ee))]
t11 <- rbindlist(lapply(names(dims11), function(d) rbind(
  data.table(a = paste("\\GRUPO", if (d == "Puno") "Puno vs rest of Peru" else d), b = "", c = "", e = "", g = "", h = ""),
  rbindlist(lapply(dims11[[d]], function(g) data.table(
    a = paste0("\\quad ", etq_g[g]), b = cel_h(g, "AI", FALSE), c = cel_h(g, "AI", TRUE),
    e = cel_h(g, "Improved sires", FALSE), g = cel_h(g, "Improved sires", TRUE),
    h = fn(h11[grupo == g][1, n_grupo])))))))
escribir_tabla(t11, "11_heterogeneidad.tex",
  caption = "Yield differential by altitude, stored forage and Puno, ENA 2022--2025 (log points)",
  label = "tab:heterogeneity",
  cab = c(" & \\multicolumn{2}{c}{AI} & \\multicolumn{2}{c}{Sires} & \\\\",
          "\\cmidrule(lr){2-3}\\cmidrule(lr){4-5}",
          "Group & FE & W-FE & FE & W-FE & N \\\\"),
  alinear = "lrrrrr", sep = "3.5pt",
  notas = paste("AI = artificial insemination. Group-specific slopes, district and year FE (W-FE: weighted",
                "by the expansion factor); SE clustered by PSU within round."))

# =============================================================================
# 11_maduracion_grupos: recientes y antiguos por grupo (una columna)
# =============================================================================
m11 <- r("11_maduracion_grupos.csv")[ponderado == FALSE]
cel_m <- function(g, k) m11[grupo == g & tramo == k, c2(f(b), fe(ee))]
t11m <- rbindlist(lapply(names(dims11), function(d) rbind(
  data.table(a = paste("\\GRUPO", if (d == "Puno") "Puno vs rest of Peru" else d), b = "", c = "", e = ""),
  rbindlist(lapply(dims11[[d]], function(g) data.table(
    a = paste0("\\quad ", etq_g[g]), b = cel_m(g, "recent"), c = cel_m(g, "old"),
    e = cel_m(g, "old minus recent")))))))
escribir_tabla(t11m, "11_maduracion_grupos.tex",
  caption = "Maturation by group: recent and old adopters of artificial insemination relative to non-adopters, ENA 2022--2025 (log points)",
  label = "tab:maturation-groups",
  cab = "Group & Recent (0--2 y) & Old (3+ y) & Old $-$ recent \\\\", alinear = "lrrr",
  notas = paste("Unweighted; district and year FE, controls of Table \\ref{tab:differential};",
                "SE clustered by PSU within round. Weighted estimates in 11\\_maduracion\\_grupos.csv."))

# =============================================================================
# 12_descomposicion: contabilidad de la brecha (una columna)
# =============================================================================
dc <- r("12_descomposicion.csv")
etq_dc <- c(gap = "Gap in log yield", Genetics = "Genetics", gen_ia = "\\quad Artificial insemination",
            gen_repr = "\\quad Improved sires", Feeding = "Feeding", Management = "Management",
            Services = "Services", `Herd size` = "Herd size", `Territory and round` = "Territory and round",
            Unexplained = "Unexplained")
dc <- dc[match(names(etq_dc), componente)]
t12 <- dc[, .(etq_dc[componente], c2(f(b), fe(ee)),
              c2(f(pct_brecha, 1), fifelse(componente == "gap", "", fe(ee_pct, 1))))]
escribir_tabla(t12, "12_descomposicion.tex",
  caption = "Accounting for the yield gap between the top decile and the median band, ENA 2022--2025",
  label = "tab:decomposition",
  cab = "Component & Log points & Share of gap (\\%) \\\\", alinear = "lrr",
  notas = paste("Median band: 45th--55th percentile. Endowment gaps valued at pooled weighted OLS coefficients;",
                "bootstrap SE (200 PSU-cluster replications). n = 28,334."))

# =============================================================================
# 12_rif: regresiones de cuantiles incondicionales (una columna). Resumida + completa
# =============================================================================
rf <- r("12_rif.csv")
etq_rf <- c(gen_ia = "Artificial insemination", gen_repr = "Improved sires", gen_emb = "Embryo transfer",
            forraje = "Stores forage", balanceado = "Concentrate feed", sales = "Mineral supplements",
            pasto_cult = "Sown pasture", ordeno = "Good milking practices", registros = "Production records",
            rotacion = "Paddock rotation", vacunas = "Vaccinates", asist_tec = "Technical assistance",
            asociado = "Association member", credito = "Obtained credit", l_hato = "Cattle (log head)")
tabla_rf <- function(terminos) {
  x <- rf[termino %in% terminos][, cel := c2(f(b), fe(ee))]
  w <- dcast(x, termino ~ modelo, value.var = "cel")
  w <- w[match(terminos, termino)]
  w[, .(etq_rf[termino], `RIF q50`, `RIF q90`)]
}
cab_rf <- " & Median (q50) & Top decile (q90) \\\\"
nota_rf <- "Recentred influence function regressions, weighted, with region, altitude band, department and year controls; SE clustered by PSU."
escribir_tabla(tabla_rf(c("gen_ia", "gen_repr", "gen_emb", "forraje", "balanceado", "ordeno", "l_hato")),
  "12_rif.tex", caption = "Unconditional quantile (RIF) regressions of log yield at the median and the 90th percentile, ENA 2022--2025",
  label = "tab:rif", cab = cab_rf, alinear = "lrr",
  notas = paste(nota_rf, "All terms in Table \\ref{tab:rif-full}."))
escribir_tabla(tabla_rf(names(etq_rf)), "12_rif_completa.tex",
  caption = "Unconditional quantile (RIF) regressions of log yield: all coefficients, ENA 2022--2025",
  label = "tab:rif-full", cab = cab_rf, alinear = "lrr", notas = nota_rf)

# =============================================================================
# 13_retorno: valor bruto del diferencial (una columna)
# =============================================================================
rt <- r("13_retorno.csv")
rt[, esp := fcase(grepl("^Binary, FE", concepto), "Adopter, W-FE",
                  grepl("AIPW", concepto), "Adopter, AIPW ATT",
                  default = paste0(sub("-", "--", sub("^Years since adoption (\\S+),.*$", "\\1", concepto)), " y, W-FE"))]
t13 <- rbindlist(lapply(c("AI", "Improved sires"), function(k) rbind(
  data.table(a = paste("\\GRUPO", if (k == "AI") "Artificial insemination" else k), b = "", c = "", d = "", e = ""),
  rt[tecnica == k, .(a = paste0("\\quad ", esp), b = c2(f(b), fe(ee)), c = c2(f(litros_vaca, 0), fe(ee_litros, 0)),
                     d = c2(f(soles_vaca, 0), fe(ee_soles, 0)), e = c2(f(soles_ua, 0), fe(ee_soles_ua, 0)))])))
escribir_tabla(t13, "13_retorno.tex",
  caption = "Gross value of the yield differential, ENA 2022--2025",
  label = "tab:returns",
  cab = c(" & Log & L cow$^{-1}$ & S/ cow$^{-1}$ & S/ farm$^{-1}$ \\\\",
          "Estimate & points & yr$^{-1}$ & yr$^{-1}$ & yr$^{-1}$ \\\\"),
  alinear = "lrrrr", sep = "3.5pt",
  notas = sprintf(paste("Litres = non-adopter yield (%s; sires %s L) $\\times$ [exp(b) $-$ 1]; adopters' price S/ %s (sires S/ %s) per litre;",
                        "farm = median cows in milk (%d; %d). W-FE: weighted FE; delta-method SE; gross of costs."),
                  fn(round(rt[tecnica == "AI", rend_base][1])), fn(round(rt[tecnica != "AI", rend_base][1])),
                  f(rt[tecnica == "AI", precio][1], 2), f(rt[tecnica != "AI", precio][1], 2),
                  rt[tecnica == "AI", vacas_mediana][1], rt[tecnica != "AI", vacas_mediana][1]))

# =============================================================================
# 14_cohortes: cohortes sintéticas (una columna)
# =============================================================================
co <- r("14_cohortes.csv")
co[, cel := fifelse(n > 0 & !is.na(n), c2(f(pct_productores_leche, 2), fe(ee_pct, 2)), "")]
co[, cohorte := sub("^before", "Before", sub("-", "--", cohorte))]
t14c <- dcast(co, cohorte ~ anio, value.var = "cel")[match(unique(co$cohorte), cohorte)]
escribir_tabla(t14c, "14_cohortes.tex",
  caption = "Synthetic adoption cohorts of artificial insemination: share of milk producers (\\%) by round",
  label = "tab:cohorts",
  cab = "Adoption cohort & 2022 & 2023 & 2024 & 2025 \\\\", alinear = "lrrrr",
  notas = paste("Cohort = survey year minus reported years of use, current AI users; design-based shares of all",
                "cow-milk producers (SE). Reported years heap at 5, 10, 15 and 20."))

# =============================================================================
# 14_robustez: resumida (ancha) + completa (ancha)
# =============================================================================
rb <- r("14_robustez.csv")
rb[, cel := c2(f(b), fe(ee))]
esp_res <- c(`Unweighted (reference)` = "Unweighted",
             `Trim 5-95 within round` = "Trim at 5th--95th percentile within round",
             `Global 1-99 trim (pooled rounds)` = "Trim at 1st--99th percentile, pooled rounds",
             `Extended controls (experience, land, sown pasture, improved females)` = "Extended controls (experience, land, sown pasture, improved females)",
             `Adding log cows milked` = "Adding log cows milked",
             `Adding dry-season NDVI and frost days (district)` = "Adding dry-season NDVI and frost days",
             `AI & sires, 2022 only (old design)` = "2022 only (previous questionnaire)",
             `AI & sires, 2023-2025 (new design)` = "2023--2025 only (new questionnaire)",
             `Any technique 2015-2025 (no 2021: not asked)` = "Any technique, 2015--2025",
             `Any technique 2015-2025 without 2019` = "Any technique, 2015--2025 without 2019",
             `Any technique 2022-2025, common controls` = "Any technique, 2022--2025, common controls")
t14 <- rbindlist(lapply(names(esp_res), function(m) {
  x <- rb[modelo == m]
  data.table(a = esp_res[[m]], b = x[termino == "gen_ia", cel][1], c = x[termino == "gen_repr", cel][1],
             d = x[termino == "gen_any", cel][1], e = fn(x$n[1]))
}))
escribir_tabla(t14, "14_robustez.tex",
  caption = "Robustness checks: yield differential (log points)",
  label = "tab:robustness",
  cab = "Specification & Artificial insemination & Improved sires & Any technique & N \\\\",
  alinear = "lrrrr", ancho = "doble",
  notas = paste("District and year FE, controls of Table \\ref{tab:differential}, weighted, SE clustered by PSU;",
                "any technique rows pool 2015--2019 and 2022--2025 (2021 did not ask). All checks in Table \\ref{tab:robustness-full}."))
etq_term <- c(gen_any = "Any technique", `gen_any:post22` = "Any technique $\\times$ 2022+", gen_ia = "AI",
              gen_repr = "Improved sires", `gen_ia:post23` = "AI $\\times$ 2023+", `post23:gen_repr` = "Sires $\\times$ 2023+",
              ia_antiguo = "Old vs recent AI", ndvi_seco = "Dry-season NDVI", heladas = "Frost days (per year)",
              `alt_banda::<2300 m:gen_ia` = "AI, $<$2,300 m", `alt_banda::2300-3500 m:gen_ia` = "AI, 2,300--3,500 m",
              `alt_banda::>3500 m:gen_ia` = "AI, $>$3,500 m", `alt_banda::<2300 m:gen_repr` = "Sires, $<$2,300 m",
              `alt_banda::2300-3500 m:gen_repr` = "Sires, 2,300--3,500 m", `alt_banda::>3500 m:gen_repr` = "Sires, $>$3,500 m")
rb[, esp := gsub("&", "\\\\&", gsub("-", "--", sub(" \\(pooled rounds\\)", ", pooled rounds", modelo)))]
rb[, primero := !duplicated(modelo)]
# En la completa el error estándar va en la misma celda para que quepa en una página
t14f <- rb[, .(a = fifelse(primero, esp, ""), t = etq_term[termino], b = paste0(f(b), " (", f(ee), ")"),
               c = f(efecto_pct, 1), d = fn(n))]
escribir_tabla(t14f, "14_robustez_completa.tex",
  caption = "Robustness checks: all specifications (dependent variable: log litres per cow per year)",
  label = "tab:robustness-full",
  cab = "Specification & Term & Log points (SE) & Effect (\\%) & N \\\\", alinear = "llrrr", ancho = "doble",
  notas = paste("District and year FE and controls of Table \\ref{tab:differential} unless stated; weighted except",
                "where noted; SE clustered by PSU within round; 2021 did not ask about genetics."))

# =============================================================================
# 18_ml_blp: proyección lineal (una columna)
# =============================================================================
bl <- r("18_ml_blp.csv")
etq_bl <- c(`(Intercept)` = "Intercept", altitud = "Altitude (1,000 m)", l_hato = "Cattle (log head)",
            forraje = "Stores forage", balanceado = "Concentrate feed", costa = "Coast", selva = "Amazon",
            puno = "Puno", ndvi_seco = "Dry-season NDVI", heladas = "Frost days per year")
bl[, cel := c2(f(b), fe(ee))]
t18b <- dcast(bl, termino ~ modelo, value.var = "cel")[match(names(etq_bl), termino)]
t18b <- t18b[, .(etq_bl[termino], AI, `Any technique`)]
escribir_tabla(t18b, "18_ml_blp.tex",
  caption = "Best linear projection of the conditional effect on producer and territorial characteristics (log points)",
  label = "tab:ml-blp",
  cab = " & Artificial insemination & Any technique \\\\", alinear = "lrr",
  notas = "Doubly robust scores of the causal forests (grf); region reference: highlands.")

# =============================================================================
# 18_ml_comparacion: resumida (estimadores binarios) + completa (con tramos)
# =============================================================================
cm <- r("18_ml_comparacion.csv")
etq_est <- c(`(1) AI & sires, FE` = "Fixed effects (1)", `(2) AI & sires, FE weighted` = "Weighted fixed effects (2)",
             `(3) AI & sires, survey design, dept FE` = "Survey design, department FE (3)",
             `AIPW ATE` = "AIPW", `AIPW ATT` = "AIPW", `IPWRA ATT` = "IPWRA", `IPWRA ATE` = "IPWRA",
             `Causal forest (AIPW)` = "Causal forest",
             `(4) Any technique, FE` = "Fixed effects (4)", `(5) Any technique, FE weighted` = "Weighted fixed effects (5)",
             `FE weighted, years bins` = "Weighted fixed effects", `GPS-IPW + RA` = "Generalized propensity score",
             `Causal forest per bin (ATT)` = "Causal forest (ATT)")
cm[, objetivo2 := sub("^AI, |^Any technique, ", "", objetivo)]
cm[, objetivo2 := fifelse(objetivo2 == "conditional", "Conditional", objetivo2)]
cm[, fila := .(c2(f(b), fe(ee)))]
cm[, efe := c2(f(efecto_pct, 1), fci(ic_inf_pct, ic_sup_pct))]
binario <- cm[!grepl("years", objetivo)]
ord_obj <- c("Conditional", "ATT", "ATE")
t18c <- rbindlist(lapply(c("AI", "Any technique"), function(k) {
  x <- binario[startsWith(objetivo, paste0(k, ","))][order(match(objetivo2, ord_obj))]
  x[, .(k = c(if (k == "AI") "AI" else "Any technique", rep("", .N - 1)), a = etq_est[estimador],
        t = objetivo2, b = fila, c = efe)]
}))
cab18 <- "Technique & Estimator & Target & Log points & Effect (\\%) [95\\% CI] \\\\"
nota18 <- paste("AI = artificial insemination; ATT/ATE: average differential on adopters/all producers. Numbers in parentheses refer to Table \\ref{tab:differential}; causal forests: grf, 2,000 trees, survey weights,",
                "PSU clusters, doubly robust scores. n = 28,333.")
escribir_tabla(t18c, "18_ml_comparacion.tex",
  caption = "Econometric and causal machine-learning estimates of the yield differential, ENA 2022--2025",
  label = "tab:mlcomparison", cab = cab18, alinear = "lllrr", ancho = "doble",
  notas = paste(nota18, "Estimates by years of use in Tables \\ref{tab:maturation} and \\ref{tab:mlcomparison-full}."))
tramos <- cm[grepl("years", objetivo)]
tramos[, tramo := sub("^AI (\\S+) years$", "\\1", objetivo)]
t18f <- rbind(t18c, rbindlist(lapply(c("0-2", "3-5", "6-10", "11+"), function(k) rbind(
  tramos[tramo == k, .(k = c(paste0("AI, ", sub("-", "--", k), " y"), rep("", .N - 1)), a = etq_est[estimador],
                       t = "ATT", b = fila, c = efe)]))))
t18f[t == "ATT" & grepl("Weighted fixed effects$|propensity", a), t := "Conditional"]
escribir_tabla(t18f, "18_ml_comparacion_completa.tex",
  caption = "Econometric and causal machine-learning estimates of the yield differential, including years of use, ENA 2022--2025",
  label = "tab:mlcomparison-full", cab = cab18, alinear = "lllrr", ancho = "doble", notas = nota18)

# =============================================================================
# 18_ml_grupos: efectos por subgrupo del bosque (una columna)
# =============================================================================
gr <- r("18_ml_grupos.csv")
dims18 <- list(Altitude = c("<2300 m", "2300-3500 m", ">3500 m"), `Herd size` = c("1-3 head", "4-10 head", ">10 head"),
               `Stored forage` = c("No stored forage", "Stores forage"), `Natural region` = c("Coast", "Highlands", "Amazon"),
               Puno = c("Puno", "Rest of Peru"))
cel_g <- function(g, d, k) gr[grupo == g & dimension == d & tecnica == k, c2(f(b), fe(ee))]
t18g <- rbindlist(lapply(names(dims18), function(d) rbindlist(lapply(seq_along(dims18[[d]]), function(i) {
  g <- dims18[[d]][i]
  data.table(a = if (i == 1) d else "", g = etq_g[g], n = fn(gr[grupo == g & dimension == d][1, n]),
             b = cel_g(g, d, "AI"), c = cel_g(g, d, "Any technique"))
}))))
escribir_tabla(t18g, "18_ml_grupos.tex",
  caption = "Average conditional effects by subgroup from causal forests, ENA 2022--2025 (log points)",
  label = "tab:ml-groups",
  cab = "Dimension & Group & N & AI & Any technique \\\\", alinear = "llrrr", sep = "3.5pt",
  notas = "AI = artificial insemination. Doubly robust averages of causal-forest scores within each subgroup; survey weights, PSU clusters.")

# =============================================================================
# flujo_datos: del archivo del INEI a la muestra (ancha)
# =============================================================================
fl <- r("flujo_datos.csv")
fl[, paso := as.integer(paso)]
etq_fl <- c(`1` = "Rows in chapter 400B (livestock by-products)", `2` = "Cow-milk producers, one row per farm",
            `3` = "Linked to chapter 500AB (practices)", `4` = "Natural persons with strata, PSU and weight",
            `5` = "Yield defined (milk output, cows milked)", `6` = "Yield within 1st--99th percentile of round",
            `7` = "Genetic-improvement question answered", `8` = "Complete controls, 2015--2019 model",
            `9` = "Complete controls, 2022--2025 models", `10` = "\\quad of which AI adopters with years of use",
            `11` = "Altitude measured at the sample point", `12` = "With farm-gate milk price (sellers)")
anios <- sort(unique(fl$anio))
tfl <- dcast(fl, paso ~ anio, value.var = "registros")
tfl[, Total := rowSums(.SD), .SDcols = as.character(anios)]
tfl <- tfl[order(paso)]
lab_fl <- paste0(tfl$paso, ". ", etq_fl[as.character(tfl$paso)])
lab_fl[tfl$paso == 10] <- etq_fl[["10"]]
# parbox: la etiqueta del paso se parte en líneas sin necesitar el paquete array
tfl_out <- data.table(a = paste0("\\parbox[t]{3.3cm}{\\raggedright ", lab_fl, "}"))
for (k in c(as.character(anios), "Total")) tfl_out[[k]] <- fifelse(tfl[[k]] == 0, "--", fn(tfl[[k]]))
escribir_tabla(tfl_out, "flujo_datos.tex",
  caption = "Data flow from the INEI files to the estimation samples, by survey round (number of records)",
  label = "tab:dataflow",
  cab = paste("Step &", paste(anios, collapse = " & "), "& Total \\\\"),
  alinear = paste0("l", strrep("r", length(anios) + 1)), ancho = "doble", sep = "2.2pt",
  notas = paste("No ENA in 2020. Records are farms except in step 1; companies (separate frame) dropped in step 4.",
                "2014 asked the genetic question but has no milk output; 2021 did not ask about genetics. Step 11: INEI 2014--18, SRTM 2023--25.",
                if (file.exists(file.path(TAB, "flujo_n_estimadores.csv"))) {
                  ne <- r("flujo_n_estimadores.csv")
                  sprintf("Model samples: %s (survey design), %s (FE, singletons dropped), %s (propensity score, altitude needed), %s (causal forest); AI adopters %s, %s and %s.",
                          fn(ne$n[1]), fn(ne$n[2]), fn(ne$n[3]), fn(ne$n[4]), fn(ne$n[5]), fn(ne$n[6]), fn(ne$n[7]))
                } else ""))

cat("tablas .tex:", paste(list.files(TAB, pattern = "\\.tex$"), collapse = " "), "\n")
guardar_sesion("23_tablas_doble_columna")
