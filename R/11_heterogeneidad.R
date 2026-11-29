# =============================================================================
# 11_heterogeneidad.R  ¿Depende el diferencial de la altitud, el forraje y Puno?
# -----------------------------------------------------------------------------
# Qué hace : estima el diferencial de IA y de reproductores mejorados por
#            grupo (pendiente propia por grupo con i(grupo, tratamiento) de
#            fixest), y la curva de maduración simplificada por grupo
#            (recientes 0-2 años y antiguos 3+ años contra no adoptantes).
#            Grupos: banda de altitud (<2300, 2300-3500, >3500 m), almacena
#            forraje o no, y Puno contra el resto del país.
#            Prueba de igualdad entre grupos con la matriz de covarianzas
#            agrupada por UPM.
# Lee      : data/processed/base_analitica.csv
# Escribe  : results/tables/11_heterogeneidad.csv/.tex, 11_maduracion_grupos.csv/.tex,
#            11_pruebas_igualdad.csv
# Tarda    : menos de 1 minuto
#
# Altitud 2022: el INEI no publicó coordenadas, se usa la mediana distrital
# de los puntos medidos en otras rondas (ver 08_). En 14_ se repite solo con
# altitud medida en el punto.
# =============================================================================

source("R/00_setup.R")
suppressMessages(library(fixest))
setFixest_nthreads(NUCLEOS)

b <- leer_base()
m <- b[en_muestra & anio >= 2022 & !is.na(gen_ia)]
m <- m[complete.cases(m[, c("ly", "gen_ia", "gen_repr", CTRL_22), with = FALSE])]
m[, g_alt := alt_banda]
m[, g_forr := factor(fifelse(forraje == 1, "Stores forage", "No stored forage"), levels = c("No stored forage", "Stores forage"))]
m[, g_puno := factor(fifelse(puno == 1, "Puno", "Rest of Peru"), levels = c("Rest of Peru", "Puno"))]
m[, ia3 := factor(fifelse(gen_ia == 0, "none", fifelse(is.na(ia_anios), NA_character_, fifelse(ia_anios >= 3, "old", "recent"))),
                  levels = c("none", "recent", "old"))]

grupos <- c(g_alt = "Altitude", g_forr = "Stored forage", g_puno = "Puno")

# Igualdad de pendientes entre grupos: chi cuadrado con contrastes sucesivos
igualdad <- function(mod, patron) {
  k <- grep(patron, names(coef(mod)))
  if (length(k) < 2) return(NA_real_)
  bb <- coef(mod)[k]; V <- vcov(mod)[k, k]
  C <- cbind(-1, diag(length(k) - 1))
  dd <- C %*% bb; W <- t(dd) %*% solve(C %*% V %*% t(C)) %*% dd
  pchisq(as.numeric(W), df = length(k) - 1, lower.tail = FALSE)
}

res <- list(); prue <- list(); mad <- list()
for (g in names(grupos)) {
  dt <- m[!is.na(get(g))]
  ct <- setdiff(CTRL_22, if (g == "g_forr") "forraje" else character(0))
  for (pond in c(FALSE, TRUE)) {
    etq <- paste0(grupos[[g]], if (pond) ", weighted" else "")
    f <- as.formula(paste0("ly ~ i(", g, ", gen_ia) + i(", g, ", gen_repr) + i(", g, ") + ",
                           paste(ct, collapse = " + "), " | ubigeo + anio"))
    mod <- if (pond) feols(f, dt, weights = ~factor, cluster = ~upm_anio) else feols(f, dt, cluster = ~upm_anio)
    tm <- tidy_mod(mod, etq)[grepl(":gen_(ia|repr)$", termino)]
    tm[, `:=`(grupo_var = grupos[[g]], tecnica = fifelse(grepl("gen_ia$", termino), "AI", "Improved sires"),
              grupo = sub("^[^:]+::([^:]+):.*$", "\\1", termino), ponderado = pond)]
    cnt <- dt[, .(n_grupo = .N, adopt_ia = sum(gen_ia), adopt_repr = sum(gen_repr)), by = .(grupo = as.character(get(g)))]
    res[[etq]] <- merge(tm, cnt, by = "grupo", all.x = TRUE)
    prue[[etq]] <- data.table(modelo = etq, grupo_var = grupos[[g]],
                              p_igualdad_ia = igualdad(mod, ":gen_ia$"), p_igualdad_repr = igualdad(mod, ":gen_repr$"))

    # Maduración por grupo: recientes y antiguos contra no adoptantes de IA
    dm <- dt[!is.na(ia3)]
    # Los niveles se codifican L1, L2... para que los nombres de columna sean
    # válidos; la etiqueta del grupo se recupera con el mismo índice.
    lvs <- levels(dm[[g]])
    for (i in seq_along(lvs)) for (cl in c("recent", "old")) {
      dm[, (paste0("D_L", i, "_", cl)) := as.integer(get(g) == lvs[i] & ia3 == cl)]
    }
    dn <- grep("^D_", names(dm), value = TRUE)
    f2 <- as.formula(paste0("ly ~ ", paste(dn, collapse = " + "), " + i(", g, ") + gen_repr + ",
                            paste(ct, collapse = " + "), " | ubigeo + anio"))
    mod2 <- if (pond) feols(f2, dm, weights = ~factor, cluster = ~upm_anio) else feols(f2, dm, cluster = ~upm_anio)
    t2 <- tidy_mod(mod2, etq)[grepl("^D_", termino)]
    t2[, `:=`(grupo_var = grupos[[g]], tramo = sub(".*_(recent|old)$", "\\1", termino),
              grupo = lvs[as.integer(sub("^D_L([0-9]+)_.*$", "\\1", termino))], ponderado = pond)]
    nn <- dm[ia3 != "none", .N, by = .(grupo = as.character(get(g)), tramo = as.character(ia3))]
    mad[[etq]] <- merge(t2, nn, by = c("grupo", "tramo"), all.x = TRUE)
    # Diferencia antiguo - reciente dentro de cada grupo
    for (i in seq_along(lvs)) {
      a <- paste0("D_L", i, "_old"); r <- paste0("D_L", i, "_recent")
      if (!all(c(a, r) %in% names(coef(mod2)))) next
      V <- vcov(mod2); d <- coef(mod2)[a] - coef(mod2)[r]; se <- sqrt(V[a, a] + V[r, r] - 2 * V[a, r])
      mad[[paste(etq, lvs[i])]] <- data.table(grupo = lvs[i], tramo = "old minus recent", termino = paste(a, "-", r),
                                          b = d, ee = se, t = d / se, p = 2 * pnorm(-abs(d / se)), modelo = etq,
                                          n = nobs(mod2), efecto_pct = 100 * (exp(d) - 1),
                                          ic_inf_pct = 100 * (exp(d - 1.96 * se) - 1), ic_sup_pct = 100 * (exp(d + 1.96 * se) - 1),
                                          grupo_var = grupos[[g]], ponderado = pond, N = NA_integer_)
    }
  }
}
het <- rbindlist(res, fill = TRUE)
mg <- rbindlist(mad, fill = TRUE)
pr <- rbindlist(prue)
fwrite(het, file.path(TAB, "11_heterogeneidad.csv"))
fwrite(mg, file.path(TAB, "11_maduracion_grupos.csv"))
fwrite(pr, file.path(TAB, "11_pruebas_igualdad.csv"))
print(het[, .(modelo, tecnica, grupo, b = round(b, 3), ee = round(ee, 3), p = signif(p, 2), pct = round(efecto_pct, 1), n_grupo, adopt_ia)])
print(mg[, .(modelo, grupo, tramo, b = round(b, 3), ee = round(ee, 3), p = signif(p, 2), pct = round(efecto_pct, 1), N)])
print(pr)

# Tabla para el manuscrito (sin ponderar y ponderado lado a lado)
het[, cel := celda(b, ee, p)]
tx <- dcast(het, grupo_var + grupo + tecnica ~ ponderado, value.var = "cel")
setnames(tx, c("FALSE", "TRUE"), c("FE", "FE weighted"))
tx <- merge(tx, unique(het[ponderado == FALSE, .(grupo_var, grupo, n_grupo, adopt_ia)]), by = c("grupo_var", "grupo"))
ORD <- c("<2300 m", "2300-3500 m", ">3500 m", "No stored forage", "Stores forage", "Rest of Peru", "Puno")
tx <- tx[order(match(grupo, ORD), tecnica)]
tx <- tx[, .(Dimension = grupo_var, Group = grupo, Technique = tecnica, `FE` , `FE weighted`,
             N = format(n_grupo, big.mark = ","), `AI adopters` = format(adopt_ia, big.mark = ","))]
escribir_tex(tx, file.path(TAB, "11_heterogeneidad.tex"),
             caption = "Heterogeneity of the yield differential by altitude, stored forage and Puno, ENA 2022--2025",
             label = "tab:heterogeneity",
             notas = paste("Group-specific slopes from a single regression per dimension (fixest i(group, treatment)), with group main effects, district and year fixed effects and the controls of Table \\ref{tab:differential}.",
                           "Equality tests across groups are in 11\\_pruebas\\_igualdad.csv. Altitude: INEI point altitude or SRTM at the segment coordinates (2023--2025); district median of measured points in 2022.",
                           "SE clustered by PSU within round."),
             alinear = "lllrrrr")

mg[, cel := celda(b, ee, p)]
t2 <- dcast(mg[ponderado == FALSE], grupo_var + grupo ~ tramo, value.var = "cel")
t2 <- t2[order(match(grupo, ORD))]
t2 <- t2[, .(Dimension = grupo_var, Group = grupo, `Recent AI (0-2 y)` = recent, `Old AI (3+ y)` = old, `Old minus recent` = `old minus recent`)]
escribir_tex(t2, file.path(TAB, "11_maduracion_grupos.tex"),
             caption = "Maturation by group: recent and old AI adopters relative to non-adopters, ENA 2022--2025",
             label = "tab:maturation-groups",
             notas = "Unweighted FE estimates; weighted versions in 11\\_maduracion\\_grupos.csv. Dummies for recent and old adopters within each group, group main effects, district and year FE, controls of Table \\ref{tab:differential}. SE clustered by PSU within round.",
             alinear = "llrrr")
guardar_sesion("11_heterogeneidad")
