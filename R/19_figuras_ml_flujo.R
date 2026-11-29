# =============================================================================
# 19_figuras_ml_flujo.R  Figuras del apéndice (versión 2, dos columnas)
# -----------------------------------------------------------------------------
# Qué hace : dibuja, desde las tablas ya estimadas (no reestima nada):
#            fig_superposicion (190 x 55) histogramas espejo de la propensión
#                              estimada por los bosques: adoptantes arriba, no
#                              adoptantes abajo; (a) alguna técnica, (b) IA
#            fig_importancia   ( 90 x 70) las 12 variables más importantes del
#                              bosque causal de la IA
#            Reemplazan a fig8_ml_superposicion y fig11_ml_importancia (las viejas
#            quedan en results/figures/archive_v1/). fig7_cohortes no se rehace:
#            las cohortes sintéticas no son interpretables porque los años de uso
#            declarados se amontonan en 5, 10, 15 y 20, y la cohorte a la que cae
#            cada productor cambia de ronda a ronda (14_cohortes.csv: la cohorte
#            2015-2017 pasa de 0,5 % a 2,6 % entre 2024 y 2025, lo que no puede
#            ocurrir con una cohorte real). La tabla 14_cohortes.tex se mantiene.
#            fig9 y fig10 ahora forman parte de fig_maduracion y
#            fig_heterogeneidad (R/15_figuras_paper.R).
# Lee      : results/tables/18_ml_propensiones.csv, 18_ml_importancia.csv
# Escribe  : results/figures/fig_superposicion, fig_importancia
#            (.pdf .eps .png .tiff; raster a 1000 dpi)
# Tarda    : unos 20 segundos
# =============================================================================

source("R/00_setup.R")
source("R/estilo_figuras.R")
PT <- 1 / ggplot2::.pt
tema <- theme_paper(8) +
  theme(legend.position = "bottom", legend.title = element_blank(),
        legend.margin = margin(0, 0, 0, 0), plot.margin = margin(1, 1.5, 0.5, 0.5, "mm"))

# El diagrama de flujo de datos lo hace R/21_diagrama_flujo.R en TikZ.
unlink(file.path(FIG, paste0("fig0_flujo_datos", c(".pdf", ".png", ".tiff", ".eps"))))

# ---- Superposición de propensiones: histogramas espejo -------------------------
# Densidad por grupo (no conteos): los no adoptantes de IA son siete veces más,
# y con conteos la forma de los adoptantes no se vería.
pp <- fread(file.path(TAB, "18_ml_propensiones.csv"))
cortes <- seq(0, 1, by = 0.02)
hist_dt <- pp[, {
  h <- hist(pmin(pmax(e_hat, 0), 1), breaks = cortes, plot = FALSE)
  .(x = h$mids, dens = h$density)
}, by = .(tecnica, W)]
hist_dt[, y := fifelse(W == 1, dens, -dens)]
hist_dt[, grupo := factor(fifelse(W == 1, "Adopters", "Non-adopters"), levels = c("Adopters", "Non-adopters"))]
n_g <- pp[, .N, by = .(tecnica, W)]

panel_sup <- function(tec, tag, titulo) {
  dt <- hist_dt[tecnica == tec]
  ymax <- max(abs(dt$y)) * 1.08
  nn <- n_g[tecnica == tec]
  ggplot(dt, aes(x, y, fill = grupo)) +
    geom_col(width = 0.02, colour = NA) +
    geom_hline(yintercept = 0, linewidth = 0.3, colour = "grey30") +
    annotate("text", x = 0.99, y = ymax * 0.92, hjust = 1, vjust = 1, family = FUENTE, size = 7 * PT,
             label = paste0("Adopters (n = ", format(nn[W == 1, N], big.mark = ","), ")"), colour = "grey15") +
    annotate("text", x = 0.99, y = -ymax * 0.92, hjust = 1, vjust = 0, family = FUENTE, size = 7 * PT,
             label = paste0("Non-adopters (n = ", format(nn[W == 0, N], big.mark = ","), ")"), colour = "grey15") +
    annotate("text", x = 0.01, y = ymax * 0.98, hjust = 0, vjust = 1, family = FUENTE, size = 7 * PT,
             fontface = "bold", label = paste0(tag, "  ", titulo), colour = "grey10") +
    scale_fill_manual(values = c(Adopters = OKABE_ITO[6], `Non-adopters` = OKABE_ITO[5]), guide = "none") +
    scale_x_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.2), expand = c(0, 0)) +
    scale_y_continuous(limits = c(-ymax, ymax), labels = function(v) formatC(abs(v), format = "g"),
                       expand = c(0, 0)) +
    labs(x = "Estimated propensity score (out-of-bag)", y = "Density") + tema
}
fig_sup <- panel_sup("Any technique", "a)", "Any genetic technique") |
  panel_sup("AI", "b)", "Artificial insemination")
guardar_figura(fig_sup, "fig_superposicion", ancho_mm = 190, alto_mm = 55)

# ---- Importancia de variables: 12 primeras -------------------------------------
vi <- fread(file.path(TAB, "18_ml_importancia.csv"))
etq <- c(gen_repr = "Improved sires", l_hato = "Herd size (log head)", forraje = "Stores forage",
         balanceado = "Concentrate feed", sales = "Mineral supplements", ordeno = "Good milking practices",
         registros = "Production records", rotacion = "Paddock rotation", vacunas = "Vaccinates",
         asist_tec = "Technical assistance", asociado = "Association member", credito = "Obtained credit",
         altitud = "Altitude", costa = "Coast", selva = "Amazon", puno = "Puno", depto_num = "Department",
         anio = "Survey round", l_exper = "Years in farming (log)", l_sup = "Farm land area (log ha)",
         pasto_cult = "Sown pasture", ndvi_seco = "Dry-season NDVI (district)",
         heladas = "Frost days per year (district)")
vi <- vi[order(-importancia)][1:12]
vi[, nombre := fifelse(variable %in% names(etq), etq[variable], variable)]
vi[, pct := 100 * importancia]
vi <- vi[order(pct)][, nombre := factor(nombre, levels = nombre)]
fig_vi <- ggplot(vi, aes(pct, nombre)) +
  geom_segment(aes(x = 0, xend = pct, yend = nombre), colour = "grey70", linewidth = 0.5) +
  geom_point(size = 1.7, colour = OKABE_ITO[5]) +
  geom_text(aes(label = formatC(pct, format = "f", digits = 1)), nudge_x = 0.8, hjust = 0,
            family = FUENTE, size = 6.5 * PT, colour = "grey25") +
  scale_x_continuous(limits = c(0, 24), breaks = seq(0, 20, 5), expand = c(0, 0)) +
  labs(x = "Importance (% of depth-weighted splits)", y = NULL) + tema +
  theme(panel.grid.major.y = element_blank(),
        panel.grid.major.x = element_line(linewidth = 0.2, colour = "grey90"),
        axis.text.y = element_text(size = 7, colour = "grey10"),
        axis.title.x = element_text(hjust = 1),
        plot.margin = margin(1.5, 2, 0.5, 0.5, "mm"))
guardar_figura(fig_vi, "fig_importancia", ancho_mm = 90, alto_mm = 70)

guardar_sesion("19_figuras_ml_flujo")
