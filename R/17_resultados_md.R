# =============================================================================
# 17_resultados_md.R  Escribe results/RESULTADOS.md desde las tablas
# -----------------------------------------------------------------------------
# Qué hace : arma el resumen de cifras para quien redacta el manuscrito, con
#            cada cifra, su error estándar y el archivo del que sale. Ninguna
#            cifra se escribe a mano: todas se leen de results/tables/.
# Lee      : results/tables/*.csv (la sección de la revisión la arma
#            R/17b_revision_md.R, que este script carga)
# Escribe  : results/RESULTADOS.md
# Tarda    : instantáneo
# =============================================================================

source("R/00_setup.R")
L <- character()
w <- function(...) L <<- c(L, paste0(...))
r <- function(f) fread(file.path(TAB, f))
n0 <- function(x) formatC(x, format = "f", digits = 0, big.mark = " ")
n1 <- function(x) formatC(x, format = "f", digits = 1, decimal.mark = ",")
n3 <- function(x) formatC(x, format = "f", digits = 3, decimal.mark = ",")
pv <- function(p) ifelse(p < 0.001, "p < 0,001", paste0("p = ", formatC(p, format = "f", digits = 3, decimal.mark = ",")))
coefl <- function(b, ee, p, pct = NULL) paste0(n3(b), " (EE ", n3(ee), "; ", pv(p), ")",
                                              if (!is.null(pct)) paste0(", ", n1(pct), " %") else "")

w("# Resultados del Paper 1: cifras clave para el manuscrito")
w("")
w("Generado por `R/17_resultados_md.R` el ", format(Sys.time(), "%d/%m/%Y %H:%M"), " (hora de Lima). ",
  "No editar a mano: se reescribe en cada corrida de `R/00_run_all.R`.")
w("")
w("Convenciones: el resultado es log(litros por vaca y año), recortado al 1-99 dentro de cada ronda. ",
  "Los coeficientes están en puntos logarítmicos; el porcentaje es 100·(exp(b) − 1). EE = error estándar ",
  "agrupado por UPM dentro de ronda, salvo que se diga bootstrap. \"FE\" = efectos fijos de distrito y año; ",
  "\"ponderado\" = factor de expansión. Solo personas naturales (las empresas son otro marco muestral). ",
  "Son diferenciales condicionales en cortes transversales, no efectos causales.")
w("")

# ---- Revisión: análisis nuevos (R/25_revision.R y cambios en 03_, 13_, 16_) --
if (file.exists(file.path(TAB, "25_resumen_robustez.csv"))) source("R/17b_revision_md.R", local = TRUE)

# ---- Muestra ---------------------------------------------------------------
fl <- r("flujo_datos.csv")
tot <- fl[, .(n = sum(registros)), by = .(paso, descripcion)]
# Versiones y fecha de los microdatos (la copia conserva la fecha del caché)
man <- fread(file.path(RAW, "MANIFEST.tsv"))
fm <- file.mtime(file.path(RAW, man$archivo))
fecha <- data.table(anio = man$anio, f = as.Date(fm))[, .(desde = min(f), hasta = max(f)), by = anio][order(anio)]
w("## Software y datos")
w("")
w("- ", R.version.string, "; grf ", as.character(packageVersion("grf")), ", fixest ", as.character(packageVersion("fixest")),
  ", survey ", as.character(packageVersion("survey")), ", data.table ", as.character(packageVersion("data.table")),
  ", haven ", as.character(packageVersion("haven")), ", nnet ", as.character(packageVersion("nnet")),
  ", ggplot2 ", as.character(packageVersion("ggplot2")),
  # faperu es una librería interna y opcional (solo la usa 08_ para una comprobación)
  if (requireNamespace("faperu", quietly = TRUE)) paste0(", faperu ", as.character(packageVersion("faperu"))), ". ",
  "Earth Engine: earthengine-api del entorno `06.-TiticacaTransparency_S2Landsat/.venv`, proyecto black-display-445217-p3.")
w("- Microdatos ENA del INEI (portal de microdatos, <https://proyectos.inei.gob.pe/microdatos/>), copiados del caché central el 28/11/2026. ",
  "Fecha de modificación de los archivos en el caché (la que traen los ZIP del INEI o la de descarga; el caché no guarda otra fecha): ",
  paste(sprintf("%s: %s", fecha$anio, ifelse(fecha$desde == fecha$hasta, format(fecha$desde, "%d/%m/%Y"),
                                              paste(format(fecha$desde, "%d/%m/%Y"), "a", format(fecha$hasta, "%d/%m/%Y")))), collapse = "; "), ".")
w("- Detalle completo de versiones en `results/logs/*_sessionInfo.txt`.")
w("")
w("# A. Datos y resultados econométricos")
w("")
w("## 1. Datos y muestra (`results/tables/flujo_datos.csv`, `08_muestra.csv`)")
w("")
for (i in seq_len(nrow(tot))) w("- Paso ", as.integer(tot$paso[i]), ". ", tot$descripcion[i], ": ", n0(tot$n[i]), " registros.")
v <- r("08_altitud_validacion.csv")
w("- Validación de la altitud SRTM contra la altitud del INEI en ", n0(v$puntos), " conglomerados 2014-2018: ",
  "correlación ", formatC(v$correlacion, format = "f", digits = 4, decimal.mark = ","), ", diferencia absoluta mediana ",
  n0(v$dif_abs_mediana_m), " m, percentil 90 ", n0(v$p90_dif_abs_m), " m (`08_altitud_validacion.csv`).")
fcl <- file.path(EXT, "clima", "clima_distrito_ronda.csv")
if (file.exists(fcl)) {
  cl <- fread(fcl)
  w("- Teledetección por distrito y ronda (`data/external/clima/clima_distrito_ronda.csv`, ", n0(nrow(cl)), " distrito-ronda): ",
    "NDVI de estación seca medio ", n3(mean(cl$ndvi_seco, na.rm = TRUE)), " (rango ", n3(min(cl$ndvi_seco, na.rm = TRUE)), " a ", n3(max(cl$ndvi_seco, na.rm = TRUE)),
    "); días de helada por año, media ", n1(mean(cl$heladas, na.rm = TRUE)), " (máximo ", n0(max(cl$heladas, na.rm = TRUE)), "). Faltantes: NDVI ",
    sum(is.na(cl$ndvi_seco)), ", heladas ", sum(is.na(cl$heladas)), ".")
}
w("")

# ---- Descriptivos ------------------------------------------------------------
de <- r("08_descriptivos.csv")
w("## 2. Descriptivos 2022-2025 por adopción de IA (`08_descriptivos.csv`, `.tex`)")
w("")
w("| Variable | Sin IA (EE) | Con IA (EE) | p |"); w("|---|---|---|---|")
for (i in seq_len(nrow(de))) {
  d <- if (de$var[i] %in% c("rend_r", "altitud")) n0 else if (de$var[i] %in% c("vacas", "hato")) n1 else n3
  w("| ", de$variable[i], " | ", d(de$no_ai[i]), " (", d(de$se_no_ai[i]), ") | ", d(de$ai[i]), " (", d(de$se_ai[i]), ") | ", pv(de$p_diff[i]), " |")
}
w("")
w("Proporciones como fracción (0-1). Rendimiento en L/vaca/año; precio en S/ por litro vendido.")
w("")

# ---- Diferencial -------------------------------------------------------------
d9 <- r("09_diferencial.csv")
# ojo: d9 tiene una columna "t" (estadístico t); los argumentos no pueden llamarse así
g9 <- function(mod_, ter_) d9[modelo == mod_ & termino == ter_]
w("## 3. Diferencial condicional (`09_diferencial.csv`, `.tex`)")
w("")
for (m in unique(d9$modelo)) for (t in c("gen_ia", "gen_repr", "gen_any")) {
  x <- g9(m, t); if (!nrow(x)) next
  w("- ", m, ", ", c(gen_ia = "IA", gen_repr = "reproductores mejorados", gen_any = "alguna técnica")[[t]], ": ",
    coefl(x$b, x$ee, x$p, x$efecto_pct), "; n = ", n0(x$n), ".")
}
x <- d9[modelo == "(1) AI & sires, FE" & termino %in% c("asist_tec", "asociado", "credito", "forraje", "balanceado", "ordeno")]
w("- Controles en el modelo (1): ", paste(sprintf("%s %s", x$termino, paste0(n3(x$b), " (", n3(x$ee), ")")), collapse = "; "), ".")
w("")

# ---- Maduración --------------------------------------------------------------
t10 <- r("10_tramos.csv"); pr <- r("10_tramos_prueba_salto.csv"); ar <- r("10_antiguos_recientes.csv")
ai <- r("10_aipw.csv"); gp <- r("10_gps_tramos.csv"); dr <- r("10_dosis_respuesta.csv")
w("## 4. Curva de maduración (`10_tramos.csv`, `10_tramos.tex`, figura `fig_maduracion`)")
w("")
w("Diferencial frente a no adoptantes de la técnica, por años desde la adopción:")
w("")
w("| Técnica, modelo | 0-2 años | 3-5 | 6-10 | 11+ |"); w("|---|---|---|---|---|")
for (m in unique(t10$modelo)) {
  x <- t10[modelo == m][match(c("0-2", "3-5", "6-10", "11+"), tramo)]
  w("| ", m, " | ", paste(paste0(n3(x$b), " (", n3(x$ee), "), ", n1(x$efecto_pct), " %, n=", x$n_tramo), collapse = " | "), " |")
}
x <- gp[match(c("0-2", "3-5", "6-10", "11+"), tramo)]
w("| AI, GPS multinomial + IPW + ajuste (bootstrap, B=", gp$B[1], ") | ",
  paste(paste0(n3(x$b), " (", n3(x$ee), "), ", n1(x$efecto_pct), " %"), collapse = " | "), " |")
w("")
for (i in seq_len(nrow(pr))) w("- Salto de 0-2 a 3-5 años con IA, ", pr$modelo[i], ": diferencia ", coefl(pr$dif[i], pr$ee[i], pr$p[i]), " (`10_tramos_prueba_salto.csv`).")
w("")
w("### Antiguos (3+ años) contra recientes (0-2), solo adoptantes (`10_antiguos_recientes.csv`, `.tex`)")
w("")
for (i in seq_len(nrow(ar))) w("- ", ar$modelo[i], ": ", coefl(ar$b[i], ar$ee[i], ar$p[i], ar$efecto_pct[i]), "; n = ", n0(ar$n[i]), ".")
w("")
w("### Estimadores doblemente robustos para IA (`10_aipw.csv`, `.tex`; balance en `10_balance.csv`)")
w("")
for (i in seq_len(nrow(ai))) w("- ", toupper(sub("_", " ", ai$estimador[i])), ": ", coefl(ai$b[i], ai$ee[i], ai$p[i], ai$efecto_pct[i]),
                              " [IC 95 %: ", n1(ai$ic_inf_pct[i]), " a ", n1(ai$ic_sup_pct[i]), " %]; bootstrap B = ", ai$B[i], ", n = ", n0(ai$n[i]), ", tratados = ", n0(ai$tratados[i]), ".")
bal <- r("10_balance.csv")
bb <- bal[!grepl("puntaje", variable)]
w("- Balance: máxima diferencia estandarizada absoluta antes de pesos ", n3(max(abs(bb$smd_sin_pesos))),
  ", después de pesos ATT ", n3(max(abs(bb$smd_con_pesos_att))), ".")
w("")
w("### Dosis-respuesta continua entre adoptantes de IA (`10_dosis_respuesta.csv`, figura `fig_maduracion` c)")
w("")
w("Rendimiento esperado relativo a 1 año de adopción (Hirano-Imbens, GPS normal sobre log(1+años); bootstrap B = ", dr$B[1], ", n = ", n0(dr$n[1]), "):")
w("")
for (i in seq_len(nrow(dr))) w("- ", dr$anios[i], " años: ", n1(dr$dif_pct[i]), " % [", n1(dr$ic_inf_pct[i]), "; ", n1(dr$ic_sup_pct[i]), "]; nivel ", n0(dr$litros[i]), " L/vaca/año.")
w("")

# ---- Heterogeneidad ----------------------------------------------------------
h <- r("11_heterogeneidad.csv"); hm <- r("11_maduracion_grupos.csv"); hp <- r("11_pruebas_igualdad.csv")
w("## 5. Heterogeneidad (`11_heterogeneidad.csv`, `11_maduracion_grupos.csv`, `11_pruebas_igualdad.csv`, figura `fig_heterogeneidad`)")
w("")
for (i in seq_len(nrow(h))) w("- ", h$modelo[i], ", ", h$tecnica[i], ", ", h$grupo[i], ": ", coefl(h$b[i], h$ee[i], h$p[i], h$efecto_pct[i]),
                             "; productores ", n0(h$n_grupo[i]), ", adoptantes de IA ", n0(h$adopt_ia[i]), ".")
w("")
w("Pruebas de igualdad entre grupos (valor p):")
w("")
for (i in seq_len(nrow(hp))) w("- ", hp$modelo[i], ": IA ", pv(hp$p_igualdad_ia[i]), "; reproductores ", pv(hp$p_igualdad_repr[i]), ".")
w("")
w("Maduración por grupo (recientes y antiguos con IA contra no adoptantes; FE sin ponderar):")
w("")
x <- hm[ponderado == FALSE]
for (i in seq_len(nrow(x))) w("- ", x$grupo_var[i], ", ", x$grupo[i], ", ", x$tramo[i], ": ", coefl(x$b[i], x$ee[i], x$p[i], x$efecto_pct[i]),
                             if (!is.na(x$N[i])) paste0("; adoptantes ", x$N[i]) else "", ".")
w("")

# ---- Descomposición ----------------------------------------------------------
dc <- r("12_descomposicion.csv"); rf <- r("12_rif.csv")
w("## 6. Brecha decil superior - mediana (`12_descomposicion.csv`, `.tex`, figura `fig_descomposicion`)")
w("")
for (i in seq_len(nrow(dc))) w("- ", dc$componente[i], ": ", n3(dc$b[i]), " puntos log (EE ", n3(dc$ee[i]), "), ",
                              n1(dc$pct_brecha[i]), " % de la brecha (EE ", n1(dc$ee_pct[i]), ").")
w("")
w("Regresiones RIF (`12_rif.csv`, `.tex`), efecto parcial incondicional:")
w("")
for (tv in c("gen_ia", "gen_repr", "forraje", "balanceado", "ordeno")) {
  a <- rf[termino == tv & modelo == "RIF q50"]; z <- rf[termino == tv & modelo == "RIF q90"]
  w("- ", tv, ": mediana ", n3(a$b), " (", n3(a$ee), "); percentil 90 ", n3(z$b), " (", n3(z$ee), ").")
}
w("")

# ---- Retorno -----------------------------------------------------------------
rt <- r("13_retorno.csv"); pc <- r("13_precio.csv")
w("## 7. Retorno bruto en soles (`13_retorno.csv`, `.tex`; precio en `13_precio.csv`)")
w("")
if (!"grupo" %in% names(pc)) pc[, grupo := "All sellers"]
for (g in unique(pc[anio == "2022-2025", grupo])) {
  p <- pc[anio == "2022-2025" & grupo == g]
  w("- Precio medio de la leche vendida 2022-2025, ", c(`All sellers` = "todos los vendedores", `AI adopters` = "adoptantes de IA",
                                                         `Improved sires` = "", `Improved sires adopters` = "adoptantes de reproductores mejorados")[[g]],
    ": S/ ", formatC(p$media, format = "f", digits = 3, decimal.mark = ","),
    " por litro (EE ", formatC(p$ee, format = "f", digits = 3, decimal.mark = ","), "), ", n0(p$n_vendedores), " vendedores.")
}
w("- Desde la revisión de nov. 2026 el retorno se valora al precio de los adoptantes de cada técnica.")
for (i in seq_len(nrow(rt))) w("- ", rt$tecnica[i], ", ", rt$concepto[i], ": ", n0(rt$litros_vaca[i]), " L/vaca/año (EE ", n0(rt$ee_litros[i]),
                              "), S/ ", n0(rt$soles_vaca[i]), " por vaca y año (EE ", n0(rt$ee_soles[i]), "), S/ ", n0(rt$soles_ua[i]),
                              " por unidad con ", rt$vacas_mediana[i], " vacas en ordeño (EE ", n0(rt$ee_soles_ua[i]), ").")
w("- Base: rendimiento de no adoptantes ", n0(rt$rend_base[1]), " L/vaca/año (IA). **No se resta costo**: la ENA no pregunta el costo de la inseminación ni del reproductor; es ingreso bruto adicional, nominal.")
w("")

# ---- Robustez ----------------------------------------------------------------
rb <- r("14_robustez.csv"); dg <- r("14_diagnostico_2019.csv"); co <- r("14_cohortes.csv")
w("## 8. Robustez (`14_robustez.csv`, `.tex`)")
w("")
for (i in seq_len(nrow(rb))) w("- ", rb$modelo[i], ", ", rb$termino[i], ": ", coefl(rb$b[i], rb$ee[i], rb$p[i], rb$efecto_pct[i]), "; n = ", n0(rb$n[i]), ".")
w("")
w("### Ronda 2019 (`14_diagnostico_2019.csv`)")
w("")
for (i in seq_len(nrow(dg))) w("- ", dg$anio[i], ": mínimo ", n0(dg$min_litros[i]), " L, p25 ", n0(dg$p25[i]), " L, ",
                              n1(dg$pct_bajo_360[i]), " % bajo 360 L, mediana de vacas ", dg$vacas_mediana[i], ".")
w("- La ficha técnica 2019 (data/raw/ENA/2019/docs/03_FICHA_TECNICA_ENA_2019) fija para subproductos pecuarios el mismo periodo de referencia que 2018: últimos 12 meses. ",
  "El salto no viene del periodo de referencia declarado; el corte en 360 litros sugiere un filtro o una regla de consistencia en la captura. Por eso la ronda 2019 se excluye en robustez.")
w("")
w("### Sesgo de supervivencia: cohortes sintéticas de IA (`14_cohortes.csv`, `.tex`, sin figura: no interpretable por el amontonamiento de años)")
w("")
w("| Cohorte | ", paste(sort(unique(co$anio)), collapse = " | "), " |"); w("|---|", strrep("---|", uniqueN(co$anio)))
for (k in unique(co$cohorte)) {
  x <- co[cohorte == k][order(anio)]
  w("| ", k, " | ", paste(paste0(formatC(x$pct_productores_leche, format = "f", digits = 2, decimal.mark = ","), " (", formatC(x$ee_pct, format = "f", digits = 2, decimal.mark = ","), ")"), collapse = " | "), " |")
}
w("")
w("Porcentaje de todos los productores de leche que hoy usan IA y la adoptaron en esa cohorte (EE). ",
  "Si una cohorte pesa menos en rondas posteriores, hubo abandono o salida de la lechería; la ENA no ",
  "identifica a quien abandonó (responde \"no aplica\"), así que los adoptantes antiguos son sobrevivientes.")
w("")

w("# B. Aprendizaje automático causal (bosques causales, grf; `R/18_ml_causal.R`)")
w("")
w("Bosques causales de ", "2 000 árboles con pesos de encuesta (sample.weights) y UPM como clusters; ",
  "efectos promedio doblemente robustos (AIPW) sobre puntajes fuera de bolsa. Covariables: los controles ",
  "econométricos, altitud, región, Puno, departamento, ronda, años en la actividad, superficie, pasto cultivado",
  if (file.exists(file.path(EXT, "clima", "clima_distrito_ronda.csv"))) ", NDVI de estación seca y días de helada por distrito." else ".")
w("")
ma <- r("18_ml_ate.csv")
w("## 9. Efecto promedio (`18_ml_ate.csv`)")
w("")
for (i in seq_len(nrow(ma))) w("- ", ma$modelo[i], ", ", ma$objetivo[i], ": ", coefl(ma$b[i], ma$ee[i], ma$p[i], ma$efecto_pct[i]),
                              " [IC 95 %: ", n1(ma$ic_inf_pct[i]), " a ", n1(ma$ic_sup_pct[i]), " %]; n = ", n0(ma$n[i]), ".")
w("")
w("## 10. Curva de maduración con bosques (`18_ml_tramos.csv`, figura `fig_maduracion` a)")
w("")
mt <- r("18_ml_tramos.csv")
w("Un bosque por tramo de años con IA contra no adoptantes; efecto en los tratados (ATT):")
w("")
for (i in seq_len(nrow(mt))) w("- ", mt$tramo[i], " años: ", coefl(mt$b[i], mt$ee[i], mt$p[i], mt$efecto_pct[i]),
                              " [", n1(mt$ic_inf_pct[i]), "; ", n1(mt$ic_sup_pct[i]), "]; adoptantes ", mt$n_tramo[i], ".")
mm <- r("18_ml_tramos_multibrazo.csv")
w("- El bosque multi-brazo (multi_arm_causal_forest) no identifica el tramo 0-2: la propensión mínima de ese brazo es ",
  trimws(formatC(mm$min_propension[1], format = "g", digits = 2)), " y su AIPW diverge (`18_ml_tramos_multibrazo.csv`). Por eso se usa un bosque por tramo con ATT.")
w("")
w("## 11. Heterogeneidad (`18_ml_grupos.csv`, `18_ml_blp.csv`, `18_ml_importancia.csv`, `18_ml_calibracion.csv`; figuras `fig_heterogeneidad` b-c, `fig_importancia`)")
w("")
gr <- r("18_ml_grupos.csv")
for (i in seq_len(nrow(gr))) w("- ", gr$tecnica[i], ", ", gr$dimension[i], ", ", gr$grupo[i], ": ", coefl(gr$b[i], gr$ee[i], gr$p[i], gr$efecto_pct[i]), "; n = ", n0(gr$n[i]), ".")
w("")
bl <- r("18_ml_blp.csv")
w("Proyección lineal del efecto condicional (best_linear_projection; altitud por 1 000 m):")
w("")
for (i in seq_len(nrow(bl))) w("- ", bl$modelo[i], ", ", bl$termino[i], ": ", coefl(bl$b[i], bl$ee[i], bl$p[i]), ".")
w("")
vi <- r("18_ml_importancia.csv")
w("Importancia de variables (bosque de IA), las cinco primeras: ",
  paste(sprintf("%s (%s)", vi$variable[1:5], formatC(vi$importancia[1:5], format = "f", digits = 3, decimal.mark = ",")), collapse = "; "), ".")
w("")
ca <- r("18_ml_calibracion.csv")
w("Calibración (test_calibration; coeficiente 1 = bien calibrado; el segundo término indica si hay heterogeneidad detectable):")
w("")
for (i in seq_len(nrow(ca))) w("- ", ca$modelo[i], ", ", ca$termino[i], ": ", coefl(ca$b[i], ca$ee[i], ca$p[i]), ".")
w("")
w("## 12. Validación: superposición y sensibilidad por ronda (`18_ml_propensiones.csv`, figura `fig_superposicion`; `18_ml_por_ronda.csv`)")
w("")
pp <- r("18_ml_propensiones.csv")
for (tq in unique(pp$tecnica)) {
  x <- pp[tecnica == tq]
  w("- ", tq, ": propensión estimada de los adoptantes entre ", n3(min(x[W == 1, e_hat])), " y ", n3(max(x[W == 1, e_hat])),
    "; de los no adoptantes entre ", n3(min(x[W == 0, e_hat])), " y ", n3(max(x[W == 0, e_hat])),
    "; ", n1(100 * mean(x$e_hat < 0.05)), " % de la muestra bajo 0,05.")
}
pr2 <- r("18_ml_por_ronda.csv")
for (i in seq_len(nrow(pr2))) w("- ", pr2$modelo[i], ", ", pr2$objetivo[i], ": ", coefl(pr2$b[i], pr2$ee[i], pr2$p[i], pr2$efecto_pct[i]),
                               "; n = ", n0(pr2$n[i]), ", adoptantes ", pr2$adoptantes[i], ".")
w("")
w("# C. Comparación entre econometría y aprendizaje automático (`18_ml_comparacion.csv`, `.tex`)")
w("")
cm <- r("18_ml_comparacion.csv")
w("| Objetivo | Enfoque | Estimador | b (EE) | % [IC 95 %] |"); w("|---|---|---|---|---|")
for (i in seq_len(nrow(cm))) w("| ", cm$objetivo[i], " | ", cm$enfoque[i], " | ", cm$estimador[i], " | ", n3(cm$b[i]), " (", n3(cm$ee[i]), ") | ",
                              n1(cm$efecto_pct[i]), " [", n1(cm$ic_inf_pct[i]), "; ", n1(cm$ic_sup_pct[i]), "] |")
w("")
w("# D. Límites")
w("")
w("## 13. Lo que no se pudo estimar")
w("")
w("- Retorno neto: falta el costo de la inseminación y de los reproductores (la ENA no lo pregunta).")
w("- Efecto causal: no hay panel de productores ni variación exógena de la adopción.")
w("- Años desde la adopción antes de 2022: la ENA 2014-2019 no los pregunta y 2021 no pregunta genética.")
w("- Altitud en el punto para 2019, 2021 y 2022: el INEI no publica coordenadas; se usó la mediana distrital.")
w("- Raza o composición genética del hato: la ENA no la registra.")
w("")
w("## 14. Figuras (`results/figures/`, PDF y EPS vectoriales, PNG y TIFF a 1000 dpi)")
w("")
for (f in sort(unique(sub("\\.(pdf|png|tiff|eps)$", "", list.files(FIG, pattern = "\\.(pdf|png|tiff|eps)$"))))) w("- `", f, "`")
writeLines(L, "results/RESULTADOS.md")
cat("RESULTADOS.md:", length(L), "líneas\n")
