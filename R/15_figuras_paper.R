# =============================================================================
# 15_figuras_paper.R  Figuras del texto principal (versión 2, dos columnas)
# -----------------------------------------------------------------------------
# Qué hace : dibuja, desde las tablas ya estimadas (no reestima nada), las
#            figuras del texto al tamaño final de la revista a dos columnas
#            (elsarticle 5p: una columna 90 mm, ancho completo 190 mm):
#            fig_series          (190 x 62) rendimiento medio y adopción por ronda
#            fig_maduracion      (190 x 68) diferencial por años de uso: IA con
#                                cuatro estimadores, reproductores, dosis-respuesta
#            fig_heterogeneidad  (190 x 75) forest plot por subgrupo
#            fig_descomposicion  ( 90 x 60) contabilidad de la brecha decil
#                                superior - mediana
#            Reemplazan a fig2a, fig2b, fig3, fig4, fig5, fig6, fig9 y fig10 (las
#            viejas quedan en results/figures/archive_v1/; el script viejo en
#            R/archive_v1/).
# Lee      : results/tables/03_rendimiento.csv, 03_adopcion_leche.csv,
#            09_diferencial.csv, 10_tramos.csv, 10_gps_tramos.csv,
#            10_dosis_respuesta.csv, 11_heterogeneidad.csv, 12_descomposicion.csv,
#            18_ml_tramos.csv, 18_ml_grupos.csv, 18_ml_ate.csv;
#            data/processed/base_analitica.csv solo para la marca de densidad
#            (años de uso observados) de la curva dosis-respuesta.
# Escribe  : results/figures/fig_series, fig_maduracion, fig_heterogeneidad,
#            fig_descomposicion (.pdf .eps .png .tiff; raster a 1000 dpi)
# Tarda    : unos 40 segundos
# =============================================================================

source("R/00_setup.R")
source("R/estilo_figuras.R")

# Texto a 7-8 pt al tamaño final: base 8 pt, números de eje 7 pt.
PT <- 1 / ggplot2::.pt                        # tamaño de geom_text en pt
tema <- theme_paper(8) +
  theme(legend.position = "bottom", legend.title = element_blank(),
        legend.margin = margin(0, 0, 0, 0), legend.box.margin = margin(-1, 0, 0, 0, "mm"),
        plot.margin = margin(1, 1.5, 0.5, 0.5, "mm"),
        plot.tag = element_text(size = 8, face = "bold", family = FUENTE),
        plot.tag.position = "topleft", plot.tag.location = "plot")
# Las etiquetas a), b), c) van en negrita dentro de cada panel, arriba a la
# izquierda, para no chocar con los títulos de eje.
lab_rend <- expression("Milk yield (L cow"^-1 * " yr"^-1 * ")")

# -----------------------------------------------------------------------------
# 1. fig_series: rendimiento medio y adopción de alguna técnica, por ronda
# -----------------------------------------------------------------------------
# Puntos con IC 95 %, línea solo dentro de cada periodo del cuestionario, franja
# gris en 2020 (no hubo ENA) y 2019 en punto hueco: en esa ronda ningún
# productor declara menos de 360 L/año (14_diagnostico_2019.csv), así que su
# nivel no es comparable con las demás.
rd <- fread(file.path(TAB, "03_rendimiento.csv"))
rd <- rd[, .(anio, valor = media, ee = ee.rend_rec)]
ad <- fread(file.path(TAB, "03_adopcion_leche.csv"))[variable == "gen_alguna"]
ad <- ad[, .(anio, valor = 100 * prop, ee = 100 * ee)]

serie <- function(dt, ylab, ylim, y_txt, nota_arriba = TRUE, tag = "a)") {
  dt <- copy(dt)[, `:=`(periodo = fifelse(anio <= 2019, "a", "b"),
                        lo = valor - 1.96 * ee, hi = valor + 1.96 * ee,
                        comparable = anio != 2019)]
  ln <- dt[comparable == TRUE]
  # tramo punteado 2018-2019: 2019 pertenece al primer periodo pero no es comparable
  pt19 <- dt[anio %in% c(2018, 2019)]
  y19 <- dt[anio == 2019]
  ggplot(dt, aes(anio, valor)) +
    annotate("rect", xmin = 2019.55, xmax = 2020.45, ymin = -Inf, ymax = Inf, fill = "grey92") +
    annotate("text", x = 2020, y = y_txt, label = "No survey", angle = 90, hjust = 0,
             family = FUENTE, size = 6.5 * PT, colour = "grey40") +
    geom_line(data = ln, aes(group = periodo), colour = OKABE_ITO[5], linewidth = 0.45) +
    geom_line(data = pt19, colour = OKABE_ITO[5], linewidth = 0.35, linetype = "22") +
    geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.22, linewidth = 0.35, colour = OKABE_ITO[5]) +
    geom_point(aes(shape = comparable), size = 1.5, colour = OKABE_ITO[5], fill = "white", stroke = 0.5,
               show.legend = FALSE) +
    scale_shape_manual(values = c(`TRUE` = 16, `FALSE` = 21)) +
    annotate("text", x = 2019, y = if (nota_arriba) y19$hi + diff(ylim) * 0.03 else y19$lo - diff(ylim) * 0.03,
             label = "not\ncomparable", vjust = if (nota_arriba) 0 else 1, lineheight = 0.85, family = FUENTE, size = 6.5 * PT, colour = "grey25") +
    annotate("text", x = 2013.75, y = ylim[2], label = tag, hjust = 0, vjust = 1, family = FUENTE,
             fontface = "bold", size = 8 * PT) +
    scale_x_continuous(breaks = 2014:2025, limits = c(2013.6, 2025.4), expand = c(0, 0)) +
    scale_y_continuous(limits = ylim, expand = c(0, 0)) +
    labs(x = "Survey round", y = ylab) + tema
}
pa <- serie(rd, lab_rend, c(650, 1100), 700)
pb <- serie(ad, "Producers using a genetic technique (%)", c(10, 50), 14.5, nota_arriba = FALSE, tag = "b)")
fig_series <- (pa | pb)
guardar_figura(fig_series, "fig_series", ancho_mm = 190, alto_mm = 62)

# -----------------------------------------------------------------------------
# 2. fig_maduracion: diferencial por años de uso y curva dosis-respuesta
# -----------------------------------------------------------------------------
ord_t <- c("0-2", "3-5", "6-10", "11+")
EST <- c("Fixed effects", "Survey-weighted fixed effects", "Generalized propensity score", "Causal forest")
COL_EST <- setNames(OKABE_ITO[c(8, 5, 6, 3)], EST)
SHP_EST <- setNames(c(16, 17, 15, 18), EST)

t10 <- fread(file.path(TAB, "10_tramos.csv"))
g10 <- fread(file.path(TAB, "10_gps_tramos.csv"))
m18 <- fread(file.path(TAB, "18_ml_tramos.csv"))
t10[, est := fifelse(grepl("weighted", modelo), EST[2], EST[1])]
mad <- rbind(t10[, .(tec, tramo, est, efecto_pct, ic_inf_pct, ic_sup_pct)],
             g10[, .(tec = "AI", tramo, est = EST[3], efecto_pct, ic_inf_pct, ic_sup_pct)],
             m18[, .(tec = "AI", tramo, est = EST[4], efecto_pct, ic_inf_pct, ic_sup_pct)])
mad[, est := factor(est, levels = EST)]
# n del tramo (adoptantes con esos años de uso) debajo de cada categoría del eje
n_tr <- unique(t10[, .(tec, tramo, n_tramo)])
eje_n <- function(tecnica) {
  x <- n_tr[tec == tecnica][match(ord_t, tramo)]
  setNames(paste0(ord_t, "\nn=", format(x$n_tramo, big.mark = ",", trim = TRUE)), ord_t)
}

panel_tramos <- function(tecnica, ylab = TRUE) {
  dt <- mad[tec == tecnica][, tramo := factor(tramo, levels = ord_t)]
  ggplot(dt, aes(tramo, efecto_pct, colour = est, shape = est)) +
    geom_hline(yintercept = 0, linewidth = 0.3, colour = "grey55") +
    geom_errorbar(aes(ymin = ic_inf_pct, ymax = ic_sup_pct), width = 0, linewidth = 0.4,
                  position = position_dodge(0.62)) +
    geom_point(size = 1.6, position = position_dodge(0.62)) +
    scale_colour_manual(values = COL_EST, drop = FALSE) +
    scale_shape_manual(values = SHP_EST, drop = FALSE) +
    scale_x_discrete(labels = eje_n(tecnica)) +
    scale_y_continuous(limits = c(-10, 80), breaks = seq(0, 75, 25), expand = c(0, 0)) +
    labs(x = "Years of use", y = if (ylab) "Yield differential vs non-adopters (%)" else NULL) +
    guides(colour = guide_legend(nrow = 1), shape = guide_legend(nrow = 1)) +
    tema + theme(axis.text.x = element_text(lineheight = 0.9))
}
# Títulos de panel como títulos de ggplot: reservan su espacio y no se cortan.
titulo_panel <- theme(plot.title = element_text(size = 7.5, face = "bold", hjust = 0, colour = "grey15",
                                                margin = margin(b = 1.2, unit = "mm")),
                      plot.title.position = "panel")
p_ia <- panel_tramos("AI") + ggtitle("a)  Artificial insemination") + titulo_panel
p_rp <- panel_tramos("Improved sires", ylab = FALSE) + ggtitle("b)  Improved sires") + titulo_panel +
  guides(colour = "none", shape = "none")

# Dosis-respuesta continua entre adoptantes de IA, con marca de densidad de los
# años observados (jitter por el amontonamiento en 5, 10, 15 y 20)
d10 <- fread(file.path(TAB, "10_dosis_respuesta.csv"))
bb <- leer_base()
set.seed(SEMILLA)
rug <- bb[en_muestra & anio >= 2022 & gen_ia %in% 1 & !is.na(ia_anios) & ia_anios <= 25,
          .(x = pmin(pmax(ia_anios, 1) + runif(.N, -0.3, 0.3), 25))]
rm(bb)
p_dr <- ggplot(d10, aes(anios, dif_pct)) +
  geom_hline(yintercept = 0, linewidth = 0.3, colour = "grey55") +
  geom_ribbon(aes(ymin = ic_inf_pct, ymax = ic_sup_pct), fill = OKABE_ITO[2], alpha = 0.3) +
  geom_line(colour = OKABE_ITO[5], linewidth = 0.5) +
  geom_point(colour = OKABE_ITO[5], size = 1.1) +
  geom_rug(data = rug, aes(x = x), inherit.aes = FALSE, sides = "b", alpha = 0.03,
           linewidth = 0.2, length = unit(1.6, "mm")) +
  ggtitle("c)  Adopters of artificial insemination") +
  scale_x_continuous(breaks = c(1, 5, 10, 15, 20, 25), limits = c(0.5, 25.5), expand = c(0, 0)) +
  scale_y_continuous(limits = c(-20, 85), breaks = seq(-20, 80, 20), expand = c(0, 0)) +
  labs(x = "Years of use", y = "Yield relative to 1 year of use (%)") + tema + titulo_panel

fig_mad <- (p_ia + p_rp + p_dr) +
  plot_layout(widths = c(1.35, 1.05, 1.1), guides = "collect") &
  theme(legend.position = "bottom", legend.key.width = unit(4, "mm"),
        legend.text = element_text(size = 7, margin = margin(l = 0.5, r = 3, unit = "mm")))
guardar_figura(fig_mad, "fig_maduracion", ancho_mm = 190, alto_mm = 68)

# -----------------------------------------------------------------------------
# 3. fig_heterogeneidad: forest plot por subgrupo
# -----------------------------------------------------------------------------
# Filas agrupadas por dimensión con encabezado; tres paneles: (a) IA con efectos
# fijos ponderados, (b) IA con bosque causal, (c) alguna técnica con bosque
# causal. Línea punteada en el efecto promedio de cada estimador.
GR <- list(Altitude = c("<2300 m", "2300-3500 m", ">3500 m"),
           `Herd size` = c("1-3 head", "4-10 head", ">10 head"),
           `Stored forage` = c("No stored forage", "Stores forage"),
           `Natural region` = c("Coast", "Highlands", "Amazon"),
           `Puno vs rest of Peru` = c("Puno", "Rest of Peru"))
dim_csv <- c(Altitude = "Altitude", `Herd size` = "Herd size", `Stored forage` = "Stored forage",
             `Natural region` = "Natural region", `Puno vs rest of Peru` = "Puno")
filas <- rbindlist(lapply(names(GR), function(d) rbind(
  data.table(dimension = d, grupo = NA_character_, cabecera = TRUE),
  data.table(dimension = d, grupo = GR[[d]], cabecera = FALSE))))
filas[, y := rev(seq_len(.N))]
etq_grupo <- c(`<2300 m` = "Below 2,300 m", `2300-3500 m` = "2,300-3,500 m", `>3500 m` = "Above 3,500 m",
               `1-3 head` = "1-3 head", `4-10 head` = "4-10 head", `>10 head` = "More than 10 head",
               `No stored forage` = "Does not store forage", `Stores forage` = "Stores forage",
               Coast = "Coast", Highlands = "Highlands", Amazon = "Amazon", Puno = "Puno",
               `Rest of Peru` = "Rest of Peru")

gr <- fread(file.path(TAB, "18_ml_grupos.csv"))
he <- fread(file.path(TAB, "11_heterogeneidad.csv"))[tecnica == "AI" & ponderado == TRUE]
he[, dimension := names(dim_csv)[match(grupo_var, dim_csv)]]
gr[, dimension := names(dim_csv)[match(dimension, dim_csv)]]
n_gr <- unique(gr[, .(dimension, grupo, n)])
filas <- merge(filas, n_gr, by = c("dimension", "grupo"), all.x = TRUE, sort = FALSE)
filas[, etiqueta := fifelse(cabecera, dimension, etq_grupo[grupo])]

ate <- fread(file.path(TAB, "18_ml_ate.csv"))
dif <- fread(file.path(TAB, "09_diferencial.csv"))
prom <- c(a = dif[termino == "gen_ia" & grepl("^\\(2\\)", modelo), efecto_pct],
          b = ate[modelo == "Causal forest, AI" & objetivo == "ATE", efecto_pct],
          c = ate[modelo == "Causal forest, any technique" & objetivo == "ATE", efecto_pct])

pan <- rbind(he[, .(panel = "a", dimension, grupo, efecto_pct, ic_inf_pct, ic_sup_pct)],
             gr[tecnica == "AI", .(panel = "b", dimension, grupo, efecto_pct, ic_inf_pct, ic_sup_pct)],
             gr[tecnica == "Any technique", .(panel = "c", dimension, grupo, efecto_pct, ic_inf_pct, ic_sup_pct)])
pan <- merge(pan, filas[cabecera == FALSE, .(dimension, grupo, y)], by = c("dimension", "grupo"))
y_cab <- filas[cabecera == TRUE, y]
ylim_h <- c(0.4, max(filas$y) + 0.6)
COL_PAN <- c(a = OKABE_ITO[5], b = OKABE_ITO[3], c = OKABE_ITO[6])
TIT_PAN <- c(a = "a) Artificial insemination\n    Survey-weighted fixed effects",
             b = "b) Artificial insemination\n    Causal forest",
             c = "c) Any genetic technique\n    Causal forest")
bandas <- data.table(y = y_cab)   # franja tenue detrás de cada encabezado

panel_forest <- function(k, xlim, brk) {
  dt <- pan[panel == k]
  p <- ggplot(dt, aes(efecto_pct, y)) +
    geom_rect(data = bandas, aes(xmin = -Inf, xmax = Inf, ymin = y - 0.5, ymax = y + 0.5),
              inherit.aes = FALSE, fill = "grey95") +
    geom_vline(xintercept = 0, linewidth = 0.3, colour = "grey55") +
    geom_vline(xintercept = prom[[k]], linewidth = 0.35, colour = "grey30", linetype = "22") +
    geom_errorbarh(aes(xmin = pmax(ic_inf_pct, xlim[1]), xmax = pmin(ic_sup_pct, xlim[2])),
                   height = 0, linewidth = 0.45, colour = COL_PAN[[k]]) +
    geom_point(size = 1.5, colour = COL_PAN[[k]], shape = 16) +
    annotate("text", x = prom[[k]], y = max(filas$y) + 0.45, hjust = -0.06, vjust = 1,
             label = paste0("Average ", formatC(prom[[k]], format = "f", digits = 0), "%"),
             family = FUENTE, size = 6.5 * PT, colour = "grey30") +
    scale_x_continuous(limits = xlim, breaks = brk, expand = c(0, 0)) +
    scale_y_continuous(limits = ylim_h, expand = c(0, 0)) +
    facet_wrap(~titulo) +
    labs(x = "Yield differential (%)", y = NULL) + tema +
    theme(axis.text.y = element_blank(), axis.ticks.y = element_blank(), axis.line.y = element_blank(),
          panel.grid.major.y = element_blank(),
          panel.grid.major.x = element_line(linewidth = 0.2, colour = "grey90"),
          strip.text = element_text(size = 7, face = "bold", hjust = 0, lineheight = 0.95,
                                    margin = margin(0, 0, 1, 0, "mm")),
          plot.margin = margin(1, 2.5, 0.5, 0.5, "mm"))
  dt_tit <- data.table(titulo = TIT_PAN[[k]])
  p$data$titulo <- TIT_PAN[[k]]
  # filas sin estimación (la regresión ponderada por grupo solo se hizo para
  # altitud, forraje y Puno)
  faltan <- setdiff(filas[cabecera == FALSE, y], dt$y)
  if (length(faltan)) p <- p + annotate("text", x = 0.03 * diff(xlim), y = faltan, hjust = 0,
                                         label = "Not estimated", family = FUENTE, fontface = "italic",
                                         size = 6.5 * PT, colour = "grey55")
  p
}
# Columna de etiquetas: encabezado en negrita, grupos con sangría y su n
p_lab <- ggplot(filas, aes(y = y)) +
  geom_rect(data = bandas, aes(xmin = -Inf, xmax = Inf, ymin = y - 0.5, ymax = y + 0.5),
            inherit.aes = FALSE, fill = "grey95") +
  geom_text(data = filas[cabecera == TRUE], aes(x = 0, label = etiqueta), hjust = 0,
            family = FUENTE, fontface = "bold", size = 7 * PT, colour = "grey10") +
  geom_text(data = filas[cabecera == FALSE], aes(x = 0.06, label = etiqueta), hjust = 0,
            family = FUENTE, size = 7 * PT, colour = "grey15") +
  geom_text(data = filas[cabecera == FALSE], aes(x = 1, label = format(n, big.mark = ",", trim = TRUE)),
            hjust = 1, family = FUENTE, size = 6.5 * PT, colour = "grey35") +
  annotate("text", x = 1, y = max(filas$y) + 1.05, label = "n", hjust = 1, vjust = 0.5,
           family = FUENTE, fontface = "italic", size = 6.5 * PT, colour = "grey35") +
  scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
  scale_y_continuous(limits = ylim_h, expand = c(0, 0)) +
  facet_wrap(~titulo) +
  theme_void(base_family = FUENTE) +
  theme(strip.text = element_text(size = 7, colour = NA, lineheight = 0.95, margin = margin(0, 0, 1, 0, "mm")),
        plot.margin = margin(1, 2, 0.5, 0.5, "mm"))
p_lab$data$titulo <- "x\nx"

fig_het <- (p_lab + panel_forest("a", c(-10, 55), seq(0, 50, 25)) +
              panel_forest("b", c(0, 110), seq(0, 100, 25)) +
              panel_forest("c", c(-20, 90), seq(-20, 80, 20))) +
  plot_layout(widths = c(0.78, 1, 1.1, 1.1))
guardar_figura(fig_het, "fig_heterogeneidad", ancho_mm = 190, alto_mm = 75)

# -----------------------------------------------------------------------------
# 4. fig_descomposicion: lollipop ordenado de la contabilidad de la brecha
# -----------------------------------------------------------------------------
dc <- fread(file.path(TAB, "12_descomposicion.csv"))
etq_dc <- c(Genetics = "Genetics", Feeding = "Feeding", Management = "Management", Services = "Services",
            `Herd size` = "Herd size", `Territory and round` = "Territory and round",
            Unexplained = "Unexplained")
dc <- dc[componente %in% names(etq_dc)]
dc[, `:=`(lo = pct_brecha - 1.96 * ee_pct, hi = pct_brecha + 1.96 * ee_pct)]
dc <- dc[order(pct_brecha)][, comp := factor(etq_dc[componente], levels = etq_dc[componente])]
dc[, txt := paste0(formatC(pct_brecha, format = "f", digits = 1), "%")]
fig_dc <- ggplot(dc, aes(pct_brecha, comp)) +
  geom_vline(xintercept = 0, linewidth = 0.3, colour = "grey55") +
  geom_segment(aes(x = 0, xend = pct_brecha, yend = comp), colour = "grey70", linewidth = 0.5) +
  geom_errorbarh(aes(xmin = lo, xmax = hi), height = 0, linewidth = 0.45, colour = OKABE_ITO[5]) +
  geom_point(size = 1.7, colour = OKABE_ITO[5]) +
  geom_text(aes(x = hi + 2, label = txt), hjust = 0, family = FUENTE, size = 7 * PT, colour = "grey15") +
  scale_x_continuous(limits = c(0, 90), breaks = seq(0, 80, 20), expand = c(0, 0)) +
  labs(x = "Share of the log-yield gap (%)", y = NULL) + tema +
  theme(panel.grid.major.y = element_blank(),
        panel.grid.major.x = element_line(linewidth = 0.2, colour = "grey90"),
        axis.text.y = element_text(size = 7, colour = "grey10"),
        plot.margin = margin(1.5, 2, 0.5, 0.5, "mm"))
guardar_figura(fig_dc, "fig_descomposicion", ancho_mm = 90, alto_mm = 60)

cat("figuras:", paste(list.files(FIG, pattern = "\\.png$"), collapse = " "), "\n")
guardar_sesion("15_figuras_paper")
