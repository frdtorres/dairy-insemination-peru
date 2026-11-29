# =============================================================================
# 09_diferencial.R  Diferencial condicional de rendimiento por adopción genética
# -----------------------------------------------------------------------------
# Qué hace : estima log(litros/vaca/año) sobre la adopción de inseminación
#            artificial (IA), reproductores mejorados y "alguna técnica", con
#            controles de alimentación, manejo, servicios y tamaño del hato,
#            efectos fijos de distrito y año y errores agrupados por UPM.
#            Tres versiones: sin ponderar, ponderada con el factor de expansión
#            y con el diseño completo (svyglm, estrato y UPM de cada ronda, con
#            efectos fijos de departamento porque 1 100 distritos no caben bien
#            en svyglm).
#            Muestras: 2022-2025 (tres técnicas por separado y todos los
#            controles) y 2015-2019 (una sola pregunta genética y menos
#            controles, porque el cuestionario no preguntaba lo demás).
# Lee      : data/processed/base_analitica.csv
# Escribe  : results/tables/09_diferencial.csv y .tex
# Tarda    : alrededor de 1 minuto
#
# Lo que se estima es un diferencial condicional, no un efecto causal: la
# adopción es una decisión del productor y la ENA es un corte transversal.
# =============================================================================

source("R/00_setup.R")
suppressMessages({library(fixest); library(survey)})
options(survey.lonely.psu = "adjust")
setFixest_nthreads(NUCLEOS)

b <- leer_base()
m22 <- b[en_muestra & anio >= 2022 & !is.na(gen_ia)]
m22 <- m22[complete.cases(m22[, c("ly", "gen_ia", "gen_repr", CTRL_22), with = FALSE])]
m15 <- b[en_muestra & anio %in% 2015:2019 & !is.na(gen_any)]
m15 <- m15[complete.cases(m15[, c("ly", "gen_any", CTRL_15), with = FALSE])]
cat("n 2022-2025:", nrow(m22), "  n 2015-2019:", nrow(m15), "\n")

f22  <- as.formula(paste("ly ~ gen_ia + gen_repr +", paste(CTRL_22, collapse = " + "), "| ubigeo + anio"))
f22a <- as.formula(paste("ly ~ gen_any +", paste(CTRL_22, collapse = " + "), "| ubigeo + anio"))
f15  <- as.formula(paste("ly ~ gen_any +", paste(CTRL_15, collapse = " + "), "| ubigeo + anio"))

mods <- list(
  "(1) AI & sires, FE" = feols(f22, m22, cluster = ~upm_anio),
  "(2) AI & sires, FE weighted" = feols(f22, m22, weights = ~factor, cluster = ~upm_anio),
  "(4) Any technique, FE" = feols(f22a, m22, cluster = ~upm_anio),
  "(5) Any technique, FE weighted" = feols(f22a, m22, weights = ~factor, cluster = ~upm_anio),
  "(6) Any technique 2015-19, FE" = feols(f15, m15, cluster = ~upm_anio),
  "(7) Any technique 2015-19, FE weighted" = feols(f15, m15, weights = ~factor, cluster = ~upm_anio)
)

# Versión con el diseño completo (estrato y UPM por ronda) y efectos fijos de
# departamento, región natural y año
ds <- svydesign(ids = ~upm_anio, strata = ~estrato_anio, weights = ~factor, data = m22, nest = TRUE)
fs <- as.formula(paste("ly ~ gen_ia + gen_repr +", paste(CTRL_22, collapse = " + "),
                       "+ factor(depto_cod) + factor(region) + factor(anio)"))
msvy <- svyglm(fs, ds)

res <- rbindlist(c(lapply(names(mods), function(k) tidy_mod(mods[[k]], k)),
                   list(tidy_mod(msvy, "(3) AI & sires, survey design, dept FE"))))
res <- res[!grepl("factor\\(|Intercept", termino)]
res[, muestra := fifelse(grepl("2015-19", modelo), "2015-2019", "2022-2025")]
fwrite(res, file.path(TAB, "09_diferencial.csv"))

# Tabla para el manuscrito: filas = términos, columnas = modelos
orden <- c("(1) AI & sires, FE", "(2) AI & sires, FE weighted", "(3) AI & sires, survey design, dept FE",
           "(4) Any technique, FE", "(5) Any technique, FE weighted",
           "(6) Any technique 2015-19, FE", "(7) Any technique 2015-19, FE weighted")
etiq <- c(gen_ia = "Artificial insemination (AI)", gen_repr = "Improved sires", gen_any = "Any genetic technique",
          l_hato = "log cattle head", forraje = "Stores forage", balanceado = "Concentrate",
          sales = "Minerals", ordeno = "Milking practices", registros = "Records",
          rotacion = "Paddock rotation", vacunas = "Vaccinates", asist_tec = "Technical assistance",
          asociado = "Association", credito = "Credit")
res[, cel := celda(b, ee, p)]
w <- dcast(res[termino %in% names(etiq)], termino ~ modelo, value.var = "cel")
w <- w[match(names(etiq), termino)][!is.na(termino)]
w[, termino := etiq[termino]]
setcolorder(w, c("termino", intersect(orden, names(w))))
nn <- res[, .(n = n[1]), by = modelo]
w <- rbind(w, as.data.table(c(list(termino = "Observations"),
                              as.list(format(nn$n[match(intersect(orden, names(w)), nn$modelo)], big.mark = ",")))),
           use.names = FALSE)
fe <- c("D, Y", "D, Y", "Dp, R, Y", "D, Y", "D, Y", "D, Y", "D, Y")
w <- rbind(w, as.data.table(c(list(termino = "Fixed effects"), as.list(fe))), use.names = FALSE)
setnames(w, c("", paste0("(", 1:7, ")")))
escribir_tex(w, file.path(TAB, "09_diferencial.tex"), tamano = "\\footnotesize", sep_col = "3pt",
             caption = "Conditional yield differential associated with genetic improvement (dependent variable: log litres per cow per year)",
             label = "tab:differential",
             notas = paste("Columns (1)--(5): ENA 2022--2025; (6)--(7): ENA 2015--2019, where a single question covers all genetic techniques and concentrate, milking and records were not asked.",
                           "(2), (5), (7) weighted by the expansion factor; (3) full survey design (strata and PSU of each round) with svyglm.",
                           "Standard errors clustered by PSU within round in parentheses.",
                           "Fixed effects: D = district, Y = year, Dp = department, R = natural region.",
                           "Yield trimmed at the 1st and 99th percentiles within round; natural persons only."),
             alinear = "lrrrrrrr")
print(res[termino %in% c("gen_ia", "gen_repr", "gen_any"), .(modelo, termino, b = round(b, 4), ee = round(ee, 4), p = signif(p, 3), efecto_pct = round(efecto_pct, 1), n)])
guardar_sesion("09_diferencial")
