# =============================================================================
# 17b_revision_md.R  Sección "Revisión: análisis nuevos" de RESULTADOS.md
# -----------------------------------------------------------------------------
# Qué hace : escribe, al principio de results/RESULTADOS.md, las cifras clave
#            de los análisis pedidos por la revisión independiente (nov. 2026)
#            y qué conclusión cambia. No se corre solo: lo carga
#            R/17_resultados_md.R con source(local = TRUE) y usa sus funciones
#            w(), r(), n0(), n1(), n3() y pv().
# Lee      : results/tables/25_*.csv, 13_retorno_rango.csv, 13_precio.csv,
#            03_rendimiento_recorte_comparacion.csv, flujo_n_estimadores.csv
# Escribe  : nada por sí mismo (agrega líneas a RESULTADOS.md vía w())
# Tarda    : instantáneo
# =============================================================================

pc_ic <- function(pc, lo, hi) paste0(n1(pc), " % [IC 95 %: ", n1(lo), " a ", n1(hi), " %]")
gd <- r("25_geo_distrito.csv"); gp <- r("25_gps_tramos_distrito.csv"); g10 <- r("10_gps_tramos.csv")
pre <- r("25_preadopcion.csv"); sup <- r("25_superposicion_recorte.csv")
da <- r("25_anios_distribucion.csv"); am <- r("25_amontonamiento.csv"); pf <- r("25_amontonamiento_perfil.csv")
ee <- r("25_errores_estandar.csv"); ru <- r("25_upm_repetidas.csv"); rs <- r("25_resumen_robustez.csv")
rg <- r("13_retorno_rango.csv"); pcs <- r("13_precio.csv"); c03 <- r("03_rendimiento_recorte_comparacion.csv")
ne <- r("flujo_n_estimadores.csv")
# Una sola fila; el filtro va como vector lógico para no depender de la
# evaluación diferida de data.table entre funciones
uno <- function(dt, k) { s <- dt[which(k)]; stopifnot(nrow(s) == 1); s }
x <- function(dt, ...) { s <- dt[...]; stopifnot(nrow(s) == 1); s }
G <- function(met, geo, rec, est) uno(gd, gd$metodo == met & gd$control_geo == geo & gd$recorte == rec & gd$estimando == est)
lin <- function(s) pc_ic(s$efecto_pct, s$ic_inf_pct, s$ic_sup_pct)

w("# Revisión: análisis nuevos (nov. 2026)")
w("")
w("Respuesta a la revisión independiente. Script `R/25_revision.R` (B = 200 réplicas bootstrap por UPM dentro de ronda, bosques de 2 000 árboles, semilla fija); ",
  "decisiones en `docs/DECISIONES_ROBUSTEZ.md`. Tabla resumen: `25_resumen_robustez.csv` / `.tex` (`tab:robust-new`).")
w("")
w("## R1. Confusión territorial: distrito en vez de departamento (`25_geo_distrito.csv`, `tab:geo-district`)")
w("")
w("Propensión logit con efectos fijos de distrito y ronda (`feglm`), modelos de resultado por brazo con efectos fijos de distrito y ronda, ",
  "en los distritos con adoptantes y no adoptantes (", n0(G("AIPW", "District", "none", "ATT")$n), " productores, ",
  n0(G("AIPW", "District", "none", "ATT")$tratados), " de ", n0(G("AIPW", "Department", "none", "ATT")$tratados), " adoptantes de IA). ",
  "El bosque recibe Y.hat y W.hat de esos modelos (ajuste cruzado por UPM).")
w("")
w("| Estimador | Departamento (actual) | Distrito (nuevo) |")
w("|---|---|---|")
for (k in list(c("AIPW", "ATT"), c("IPWRA", "ATT"), c("CF", "ATT"), c("AIPW", "ATE"), c("IPWRA", "ATE"), c("CF", "ATE"))) {
  w("| ", sub("CF", "Bosque causal", k[1]), " ", k[2], " | ", lin(G(k[1], "Department", "none", k[2])), " | ", lin(G(k[1], "District", "none", k[2])), " |")
}
w("")
w("Referencia: regresión con efectos fijos de distrito 23,0 % (sin ponderar) y 29,8 % (ponderada); diseño completo con departamento 43,7 %. ",
  "El mismo MCO ponderado con efectos fijos de departamento da ", n1(x(rs, Estimator == "OLS FE, weighted" & Geography == "Department")$efecto_pct),
  " %: la distancia entre 23-30 % y 44 % viene del control geográfico, no del estimador.")
w("")
w("Tramos de años, IPWRA ATT con un logit por tramo (`25_gps_tramos_distrito.csv`, `tab:gps-district`):")
w("")
w("| Tramo | GPS multinomial, depto. (10_) | IPWRA binario, depto. | IPWRA binario, distrito |")
w("|---|---|---|---|")
for (k in c("0-2", "3-5", "6-10", "11+")) {
  a <- uno(g10, g10$tramo == k); bd <- uno(gp, gp$tramo == k & gp$control_geo == "Department"); bi <- uno(gp, gp$tramo == k & gp$control_geo == "District")
  w("| ", k, " | ", lin(a), " | ", lin(bd), " | ", lin(bi), " |")
}
w("")
w("## R2. Solo controles previos a la adopción (`25_preadopcion.csv`, `tab:preadoption`)")
w("")
w("Previos: log del hato, log(1 + años en la actividad), efectos fijos de distrito y ronda. Completa: además forraje, concentrado, sales, ordeño, registros, rotación, vacunas, asistencia, asociación, crédito y reproductores.")
w("")
w("| Término | Completa, FE | Completa, ponderado | Previos + reproductores, FE | Previos + reproductores, ponderado | Solo previos, FE | Solo previos, ponderado |")
w("|---|---|---|---|---|---|---|")
P <- function(c, wt, tr) uno(pre, pre$controles == c & pre$ponderado == wt & pre$tramo == tr)
for (tr in c("Binary", "0-2", "3-5", "6-10", "11+")) {
  w("| ", if (tr == "Binary") "IA (binaria)" else paste("IA", tr, "años"), " | ",
    paste(sapply(list(c("full", FALSE), c("full", TRUE), c("pre_sires", FALSE), c("pre_sires", TRUE), c("pre", FALSE), c("pre", TRUE)),
                 function(z) { s <- P(z[1], as.logical(z[2]), tr); paste0(n1(s$efecto_pct), " % (", n3(s$ee), ")") }), collapse = " | "), " |")
}
sv <- x(pre, controles == "pre_sires_svy")
w("")
w("- Diseño completo con departamento y controles previos + reproductores: ", lin(sv), " (frente a 43,7 % con la especificación completa).")
w("")
w("## R3. Superposición: recorte de la propensión a [0,05; 0,95] (`25_superposicion_recorte.csv`, `tab:overlap-trim`)")
w("")
for (i in seq_len(nrow(sup))) w("- ", sup$propension[i], ", ", c(Department = "departamento", District = "distrito")[[sup$control_geo[i]]], ": ",
                               n1(sup$pct_bajo_005[i]), " % bajo 0,05 y ", n1(sup$pct_sobre_095[i]), " % sobre 0,95; se recorta el ",
                               n1(sup$pct_recortado[i]), " % de los productores y el ", n1(sup$pct_tratados_recortados[i]), " % de los adoptantes.")
w("")
w("| Estimador | Depto., sin recorte | Depto., recortado | Distrito, sin recorte | Distrito, recortado |")
w("|---|---|---|---|---|")
for (k in list(c("AIPW", "ATT"), c("IPWRA", "ATT"), c("CF", "ATT"), c("AIPW", "ATE"), c("IPWRA", "ATE"), c("CF", "ATE"))) {
  w("| ", sub("CF", "Bosque causal", k[1]), " ", k[2], " | ", lin(G(k[1], "Department", "none", k[2])), " | ", lin(G(k[1], "Department", "[0.05, 0.95]", k[2])),
    " | ", lin(G(k[1], "District", "none", k[2])), " | ", lin(G(k[1], "District", "[0.05, 0.95]", k[2])), " |")
}
w("")
w("- Estimandos defendibles: el **ATT** (la propensión de los adoptantes no llega a 1) y el **ATE recortado** (población de superposición). ",
  "El ATE sin recortar extrapola a casi la mitad de la muestra con propensión < 0,05 y no debe ser cifra principal.")
w("")
w("## R4. Amontonamiento de los años declarados (`25_anios_distribucion.csv`, `25_amontonamiento.csv`, `tab:years-heaping`, `tab:heaping`)")
w("")
w("- ", n1(sum(da[grupo %in% c("5", "10", "15", "20"), pct])), " % de los adoptantes de IA declara exactamente 5, 10, 15 o 20 años (5: ", n1(x(da, grupo == "5")$pct),
  " %; 10: ", n1(x(da, grupo == "10")$pct), " %; 15: ", n1(x(da, grupo == "15")$pct), " %; 20: ", n1(x(da, grupo == "20")$pct), " %). ",
  "Índice tipo Whipple (3-32 años) = ", round(da$whipple_3_32[1]), " (100 sin amontonamiento, 500 todo en múltiplos de 5).")
etq_am <- c(base = "Tramos originales", alt = "Tramos 0-3, 4-7, 8-12, 13+", ex4 = "Originales sin 5, 10, 15, 20",
            ex5 = "Originales sin múltiplos de 5", altex = "Alternativos sin 5, 10, 15, 20")
w("")
w("| Especificación | Tramo 1 | Tramo 2 | Tramo 3 | Tramo 4 |")
w("|---|---|---|---|---|")
for (v in names(etq_am)) for (wt in c(FALSE, TRUE)) {
  s <- am[variante == v & ponderado == wt][order(orden)]
  w("| ", etq_am[[v]], if (wt) ", ponderado" else ", FE", " | ",
    paste(paste0(s$tramo, ": ", n1(s$efecto_pct), " % (", n3(s$ee), "; n = ", s$n_tramo, ")"), collapse = " | "), " |")
}
w("")
w("## R5. Recorte del rendimiento en 03_ (`03_rendimiento.csv`, `03_rendimiento_recorte_comparacion.csv`)")
w("")
w("`R/03_descriptivos.R` recorta ahora al 1-99 de cada ronda (antes, global). Rendimiento medio por ronda, por ronda frente a global (L/vaca/año): ",
  paste(sprintf("%d: %s frente a %s (%s %%)", c03$anio, n0(c03$media_por_ronda), n0(c03$media_global), n1(c03$dif_pct)), collapse = "; "), ". ",
  "La mayor diferencia es ", n1(c03[which.max(abs(dif_pct)), dif_pct]), " % en ", c03[which.max(abs(dif_pct)), anio],
  ". Los modelos (08_ en adelante) ya usaban el recorte por ronda: no cambia ningún coeficiente. Se regeneró `fig_series`.")
w("")
w("## R6. Retorno al precio de los adoptantes y como rango (`13_retorno_rango.csv`, `tab:returns-range`)")
w("")
pa <- x(pcs, grupo == "AI adopters"); pt <- x(pcs, grupo == "All sellers" & anio == "2022-2025")
w("- Precio de los adoptantes de IA que venden: S/ ", formatC(pa$media, format = "f", digits = 3, decimal.mark = ","), " por litro (todos los vendedores: S/ ",
  formatC(pt$media, format = "f", digits = 3, decimal.mark = ","), ").")
for (i in seq_len(nrow(rg))) w("- ", c(AI = "IA", `Improved sires` = "Reproductores")[[rg$tecnica[i]]], ", ", rg$concepto[i], ": ", n0(rg$litros_vaca[i]), " L/vaca/año; S/ ",
                              n0(rg$soles_vaca[i]), " por vaca y año [", n0(rg$ic_inf_soles_vaca[i]), "; ", n0(rg$ic_sup_soles_vaca[i]), "]; S/ ", n0(rg$soles_ua[i]),
                              " por unidad con ", rg$vacas_mediana[i], " vacas en ordeño [", n0(rg$ic_inf_soles_ua[i]), "; ", n0(rg$ic_sup_soles_ua[i]), "].")
w("")
w("## R7. Flujo de datos y tamaños de muestra (`flujo_datos.csv`, `flujo_n_estimadores.csv`)")
w("")
w("- Paso 07 corregido: 2014 sí pregunta mejoramiento genético (P501A_16), pero su capítulo 400B no trae producción de leche, así que ningún registro de 2014 llega al paso 5; 2021 no pregunta genética.")
for (i in seq_len(nrow(ne))) w("- ", ne$muestra[i], ": ", n0(ne$n[i]), if (!is.na(ne$quitados[i]) && ne$quitados[i] > 0) paste0(" (", n0(ne$quitados[i]), " menos)") else "", ".")
w("")
w("## R8. Error estándar: UPM repetidas y nivel de agrupación (`25_errores_estandar.csv`, `25_upm_repetidas.csv`, `tab:clusters`)")
w("")
for (i in seq_len(nrow(ru))) w("- ", ru$periodo[i], ": ", n0(ru$upm[i]), " UPM; ", n0(ru$en_2_o_mas_rondas[i]), " (", n1(ru$pct_repetidas[i]), " %) aparecen en dos o más rondas.")
for (i in seq_len(nrow(ee))) w("- ", ee$modelo[i], ", agrupado por ", ee$agrupacion[i], " (", n0(ee$grupos[i]), " grupos): EE ", n3(ee$ee[i]),
                              " (", n1(ee$ratio_vs_upm_ronda[i]), " veces el EE por UPM-ronda), ", pc_ic(ee$efecto_pct[i], ee$ic_inf_pct[i], ee$ic_sup_pct[i]), ".")
w("")
# ---- Qué conclusión cambia --------------------------------------------------
# Las cifras se leen de las tablas; el texto describe el patrón que mostraron
# en la corrida de nov. 2026 (si una corrida futura cambia el patrón, revisar).
A <- function(c, wt, tr) P(c, wt, tr)$efecto_pct
amv <- function(v, wt) am[variante == v & ponderado == wt][order(orden), efecto_pct]
ee_d <- ee[agrupacion == "District", range(ratio_vs_upm_ronda)]
w("## Qué conclusión cambia")
w("")
w("1. **La cifra de 43,7 % (diseño completo, efectos fijos de departamento) no es defendible como diferencial principal.** Es confusión territorial: ",
  "el MCO ponderado con departamento da lo mismo (", n1(x(rs, Estimator == "OLS FE, weighted" & Geography == "Department")$efecto_pct), " %) y, al controlar por distrito, ",
  "AIPW ATT ", lin(G("AIPW", "District", "none", "ATT")), " e IPWRA ATT ", lin(G("IPWRA", "District", "none", "ATT")),
  " coinciden con la regresión con efectos fijos de distrito (23,0-29,8 %). Los ATT con departamento (29,7-38,6 %) y el bosque con departamento (ATE 42,8 %) sobrestiman. ",
  "Rango defendible del diferencial de la IA: alrededor de 20-30 %.")
w("2. **El bosque causal con distrito es inestable sin recorte** (ATT ", lin(G("CF", "District", "none", "ATT")), "): las propensiones con efectos fijos de distrito llegan a 0 y 1. ",
  "Recortado a [0,05; 0,95] da ATT ", lin(G("CF", "District", "[0.05, 0.95]", "ATT")), ", compatible con los demás. No conviene presentar el bosque como la estimación central.")
w("3. **Superposición.** Con propensión logit por departamento se recorta el ", n1(x(sup, propension == "Logit (AIPW/IPWRA)" & control_geo == "Department")$pct_recortado),
  " % de la muestra; el ATT cambia poco (", n1(G("AIPW", "Department", "none", "ATT")$efecto_pct), " a ", n1(G("AIPW", "Department", "[0.05, 0.95]", "ATT")$efecto_pct),
  " % con departamento; ", n1(G("AIPW", "District", "none", "ATT")$efecto_pct), " a ", n1(G("AIPW", "District", "[0.05, 0.95]", "ATT")$efecto_pct), " % con distrito). ",
  "Reportar ATT y ATE recortado; el ATE sin recortar no.")
w("4. **Mediadores.** Con solo controles previos el diferencial sube (", n1(A("pre_sires", FALSE, "Binary")), " % sin ponderar y ", n1(A("pre_sires", TRUE, "Binary")),
  " % ponderado, con reproductores; ", n1(A("pre", FALSE, "Binary")), " % y ", n1(A("pre", TRUE, "Binary")), " % sin ellos). ",
  "La especificación completa da, por tanto, un diferencial «neto» de prácticas que pueden ser canales de la IA; el diferencial total asociado está más cerca de 30-36 %. El signo y la significación no cambian.")
w("5. **Maduración: la conclusión se debilita.** Con efectos fijos sin ponderar el primer tramo es menor en todas las variantes (tramos originales ",
  paste(n1(amv("base", FALSE)), collapse = " / "), " %; alternativos ", paste(n1(amv("alt", FALSE)), collapse = " / "), " %; sin 5, 10, 15, 20: ",
  paste(n1(amv("ex4", FALSE)), collapse = " / "), " %). Pero ponderado el primer tramo ya no es menor (alternativos ", paste(n1(amv("alt", TRUE)), collapse = " / "),
  " %), y con propensión por distrito el perfil es plano o decreciente (IPWRA ", paste(n1(gp[control_geo == "District"][match(c("0-2", "3-5", "6-10", "11+"), tramo), efecto_pct]), collapse = " / "),
  " %). Lo robusto es que los adoptantes recientes (0-3 años) muestran un diferencial menor en la estimación sin ponderar; ",
  "un aumento sostenido con los años no se sostiene, y el amontonamiento (", n1(sum(da[grupo %in% c("5", "10", "15", "20"), pct])), " % en 5, 10, 15 y 20) impide leer la forma fina de la curva.")
w("6. **Retorno.** Al precio de los adoptantes de IA (S/ ", formatC(pa$media, format = "f", digits = 2, decimal.mark = ","), ") el ingreso bruto adicional va de S/ ",
  n0(rg[tecnica == "AI"][1, soles_vaca]), " a S/ ", n0(rg[tecnica == "AI"][2, soles_vaca]), " por vaca y año (S/ ", n0(rg[tecnica == "AI"][1, soles_ua]), " a S/ ",
  n0(rg[tecnica == "AI"][2, soles_ua]), " por unidad con ", rg[tecnica == "AI"][1, vacas_mediana], " vacas en ordeño); antes se citaba S/ 373 por vaca al precio de todos los vendedores.")
w("7. **Sin cambios:** el recorte por ronda en 03_ mueve la serie descriptiva como máximo ", n1(max(abs(c03$dif_pct))), " % y no toca los modelos; ",
  "agrupar por distrito multiplica el EE por ", n1(ee_d[1]), "-", n1(ee_d[2]), " y no cambia ninguna significación.")
w("")
w("---")
w("")
