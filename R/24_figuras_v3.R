# =============================================================================
# 24_figuras_v3.R  Figuras del texto principal (versión 3, envío a una columna)
# -----------------------------------------------------------------------------
# Qué hace : redibuja de cero, desde las tablas ya estimadas (no reestima nada),
#            las cuatro figuras del texto con un diseño compacto y un solo
#            mensaje por figura, para el formato de envío a una columna
#            (ancho de texto ~165 mm):
#            fig_series          (165 x 70) rendimiento medio (arriba) y % de
#                                productores con alguna técnica genética (abajo)
#            fig_maduracion      ( 85 x 70) ganancia de la IA por años de uso
#            fig_heterogeneidad  ( 85 x 80) efecto de la IA por subgrupo (bosque causal)
#            fig_descomposicion  (165 x 40) reparto de la brecha decil superior - mediana
#            Reemplaza a las figuras de R/15_figuras_paper.R (versión 2, guardadas en
#            results/figures/archive_v2/). Si se vuelve a correr el script 15,
#            sobrescribe estas: correr este después.
# Lee      : results/tables/03_rendimiento.csv, 03_adopcion_leche.csv,
#            10_tramos.csv, 10_gps_tramos.csv, 18_ml_tramos.csv,
#            18_ml_grupos.csv, 18_ml_ate.csv, 12_descomposicion.csv
# Escribe  : results/figures/fig_series, fig_maduracion, fig_heterogeneidad,
#            fig_descomposicion (.pdf .eps .png .tiff; raster a 600 dpi)
# Tarda    : unos 20 segundos
# =============================================================================

Sys.setenv(OMP_NUM_THREADS = "1")
source("R/00_setup.R")
source("R/estilo_figuras.R")
DPI_RASTER <- 600                 # guardar_figura() lo lee del entorno global

PT <- 1 / ggplot2::.pt            # tamaño de geom_text en pt
AZUL <- OKABE_ITO[5]              # color de la IA / del estimador principal
AZUL_T <- "#cfe0ee"               # banda tenue sin transparencia (EPS limpio)
GRIS_NC <- "grey70"               # 2019, no comparable
tema <- theme_paper(8) +
  theme(plot.margin = margin(1, 1.5, 0.5, 0.5, "mm"),
        plot.title = element_text(size = 8, face = "bold", hjust = 0, colour = "grey10",
                                  margin = margin(b = 1, unit = "mm")),
        plot.title.position = "plot")
txt <- function(...) annotate("text", family = FUENTE, ...)

# -----------------------------------------------------------------------------
# 1. fig_series: dos filas con el mismo eje de años
# -----------------------------------------------------------------------------
# 2019 en gris: ese año ningún productor declara menos de 360 L (14_diagnostico_2019.csv).
# 2020 sin encuesta; 2021 sin pregunta de genética; 2014 sin rendimiento.
X_ANIOS <- scale_x_continuous(breaks = 2014:2025, limits = c(2013.5, 2025.5), expand = c(0, 0))

rd <- fread(file.path(TAB, "03_rendimiento.csv"))[, .(anio, valor = media, ee = ee.rend_rec)]
rd[, `:=`(lo = valor - 1.96 * ee, hi = valor + 1.96 * ee,
          periodo = fifelse(anio <= 2019, "a", "b"))]
ok <- rd[anio != 2019]; nc <- rd[anio == 2019]

p_rd <- ggplot(ok, aes(anio, valor, group = periodo)) +
  geom_ribbon(aes(ymin = lo, ymax = hi), fill = AZUL_T) +
  geom_line(colour = AZUL, linewidth = 0.5) +
  geom_point(colour = AZUL, size = 1.5) +
  geom_errorbar(data = nc, aes(ymin = lo, ymax = hi), width = 0, colour = GRIS_NC, linewidth = 0.4) +
  geom_point(data = nc, colour = GRIS_NC, size = 1.5) +
  txt(x = 2019, y = nc$hi + 12, label = "not comparable", vjust = 0, size = 6.5 * PT, colour = "grey45") +
  txt(x = 2020, y = 800, label = "no survey", size = 6.5 * PT, colour = "grey45") +
  txt(x = 2014, y = 800, label = "no data", size = 6.5 * PT, colour = "grey45") +
  X_ANIOS +
  scale_y_continuous(limits = c(650, 1080), breaks = seq(700, 1000, 100), expand = c(0, 0),
                     labels = label_comma()) +
  labs(title = "a) Mean milk yield (L per cow per year)", x = NULL, y = NULL) + tema +
  theme(axis.text.x = element_blank(), axis.ticks.x = element_blank())

ad <- fread(file.path(TAB, "03_adopcion_leche.csv"))[variable == "gen_alguna", .(anio, valor = 100 * prop)]
ad[, col := fifelse(anio == 2019, "nc", "ok")]
p_ad <- ggplot(ad, aes(anio, valor)) +
  geom_col(aes(fill = col), width = 0.62, show.legend = FALSE) +
  geom_text(aes(label = sprintf("%.0f", valor), colour = col), vjust = -0.45, family = FUENTE,
            size = 7 * PT, show.legend = FALSE) +
  scale_fill_manual(values = c(ok = OKABE_ITO[3], nc = "grey82")) +
  scale_colour_manual(values = c(ok = "grey10", nc = "grey50")) +
  txt(x = 2020, y = 6, label = "no survey", size = 6.5 * PT, colour = "grey45") +
  txt(x = 2021, y = 6, label = "not asked", size = 6.5 * PT, colour = "grey45") +
  X_ANIOS +
  scale_y_continuous(limits = c(0, 46), expand = c(0, 0)) +
  labs(title = "b) Producers using any genetic-improvement technique (%)", x = NULL, y = NULL) + tema +
  theme(axis.text.y = element_blank(), axis.ticks.y = element_blank(), axis.line.y = element_blank(),
        panel.grid.major.y = element_blank())

fig_series <- p_rd / p_ad + plot_layout(heights = c(1.45, 1))
guardar_figura(fig_series, "fig_series", ancho_mm = 165, alto_mm = 70)

# -----------------------------------------------------------------------------
# 2. fig_maduracion: ganancia de la IA por años de uso
# -----------------------------------------------------------------------------
ord_t <- c("0-2", "3-5", "6-10", "11+")
# Estimador principal = el que cita el texto (efectos fijos de distrito y año, sin ponderar).
EST_P <- "Fixed effects"
EST_O <- c("Survey-weighted fixed effects", "Generalized propensity score", "Causal forest")

t10 <- fread(file.path(TAB, "10_tramos.csv"))[tec == "AI"]
g10 <- fread(file.path(TAB, "10_gps_tramos.csv"))
m18 <- fread(file.path(TAB, "18_ml_tramos.csv"))
pri <- t10[!grepl("weighted", modelo), .(tramo, efecto_pct, ic_inf_pct, ic_sup_pct, n_tramo)]
otr <- rbind(t10[grepl("weighted", modelo), .(tramo, est = EST_O[1], efecto_pct)],
             g10[, .(tramo, est = EST_O[2], efecto_pct)],
             m18[, .(tramo, est = EST_O[3], efecto_pct)])
pri[, x := match(tramo, ord_t)]
otr[, x := match(tramo, ord_t) + c(0.2, 0.3, 0.4)[match(est, EST_O)]]
pri[, est := EST_P]
eje <- pri[order(x), paste0(tramo, "\nn = ", format(n_tramo, big.mark = ",", trim = TRUE))]

niv <- c(EST_P, EST_O)
p_mad <- ggplot() +
  geom_hline(yintercept = 0, linewidth = 0.3, colour = "grey55") +
  geom_errorbar(data = pri, aes(x, ymin = ic_inf_pct, ymax = ic_sup_pct), width = 0,
                linewidth = 0.5, colour = AZUL) +
  geom_line(data = pri, aes(x, efecto_pct), colour = AZUL, linewidth = 0.5) +
  geom_point(data = pri, aes(x, efecto_pct, shape = est, colour = est, size = est), stroke = 0.4) +
  geom_point(data = otr, aes(x, efecto_pct, shape = est, colour = est, size = est), stroke = 0.4) +
  scale_shape_manual(values = setNames(c(16, 1, 2, 0), niv), breaks = niv, name = NULL) +
  scale_colour_manual(values = setNames(c(AZUL, rep("grey45", 3)), niv), breaks = niv, name = NULL) +
  scale_size_manual(values = setNames(c(2.2, 1.1, 1.1, 1.1), niv), breaks = niv, name = NULL) +
  scale_x_continuous(breaks = 1:4, labels = eje, limits = c(0.6, 4.6), expand = c(0, 0)) +
  scale_y_continuous(limits = c(-4, 60), breaks = seq(0, 60, 20), expand = c(0, 0)) +
  labs(x = "Years of artificial insemination use", y = "Yield gain vs non-adopters (%)") +
  guides(shape = guide_legend(ncol = 2), colour = guide_legend(ncol = 2), size = guide_legend(ncol = 2)) +
  tema + theme(legend.position = "top", legend.justification = "left",
               legend.text = element_text(size = 6.5, margin = margin(l = 0.3, unit = "mm")),
               legend.key.size = unit(2.6, "mm"), legend.spacing.y = unit(0, "mm"),
               legend.margin = margin(0, 0, 0, 0), legend.box.margin = margin(0, 0, -2, -8, "mm"),
               axis.text.x = element_text(lineheight = 0.9))
guardar_figura(p_mad, "fig_maduracion", ancho_mm = 85, alto_mm = 70)

# -----------------------------------------------------------------------------
# 3. fig_heterogeneidad: efecto de la IA por subgrupo, bosque causal
# -----------------------------------------------------------------------------
GR <- list(Altitude = c("<2300 m", "2300-3500 m", ">3500 m"),
           `Herd size` = c("1-3 head", "4-10 head", ">10 head"),
           `Stored forage` = c("No stored forage", "Stores forage"),
           `Natural region` = c("Coast", "Highlands", "Amazon"),
           `Puno vs rest of Peru` = c("Puno", "Rest of Peru"))
dim_csv <- c(Altitude = "Altitude", `Herd size` = "Herd size", `Stored forage` = "Stored forage",
             `Natural region` = "Natural region", `Puno vs rest of Peru` = "Puno")
etq <- c(`<2300 m` = "Below 2,300 m", `2300-3500 m` = "2,300-3,500 m", `>3500 m` = "Above 3,500 m",
         `1-3 head` = "1-3 head", `4-10 head` = "4-10 head", `>10 head` = "More than 10 head",
         `No stored forage` = "Does not store forage", `Stores forage` = "Stores forage",
         Coast = "Coast", Highlands = "Highlands", Amazon = "Amazon", Puno = "Puno",
         `Rest of Peru` = "Rest of Peru")
filas <- rbindlist(lapply(names(GR), function(d) rbind(
  data.table(dimension = d, grupo = NA_character_, cab = TRUE),
  data.table(dimension = d, grupo = GR[[d]], cab = FALSE))))
# medio renglón de aire antes de cada encabezado (menos el primero)
filas[, paso := fifelse(cab & seq_len(.N) > 1, 1.5, 1)]
filas[, y := -cumsum(paso)]
filas[, etiqueta := fifelse(cab, dimension, etq[grupo])]

gr <- fread(file.path(TAB, "18_ml_grupos.csv"))[tecnica == "AI"]
gr[, dimension := names(dim_csv)[match(dimension, dim_csv)]]
gr <- merge(gr, filas[cab == FALSE, .(dimension, grupo, y)], by = c("dimension", "grupo"))
filas <- merge(filas, gr[, .(dimension, grupo, n)], by = c("dimension", "grupo"), all.x = TRUE)
ate <- fread(file.path(TAB, "18_ml_ate.csv"))[modelo == "Causal forest, AI" & objetivo == "ATE", efecto_pct]

XL <- c(-5, 110)
p_het <- ggplot(gr, aes(efecto_pct, y)) +
  geom_vline(xintercept = 0, linewidth = 0.3, colour = "grey55") +
  geom_vline(xintercept = ate, linewidth = 0.35, colour = "grey35", linetype = "22") +
  geom_errorbar(aes(xmin = ic_inf_pct, xmax = ic_sup_pct), width = 0, orientation = "y", linewidth = 0.45, colour = AZUL) +
  geom_point(size = 1.5, colour = AZUL) +
  txt(x = ate + 1.5, y = max(filas$y) + 0.9, label = paste0("average ", round(ate), "%"),
      hjust = 0, size = 6.5 * PT, colour = "grey30") +
  scale_x_continuous(breaks = seq(0, 100, 25), expand = c(0, 0)) +
  scale_y_continuous(expand = c(0, 0)) +
  coord_cartesian(xlim = XL, ylim = c(min(filas$y) - 0.7, max(filas$y) + 1.5), clip = "off") +
  labs(x = "Yield gain (%)", y = NULL) + tema +
  theme(axis.text.y = element_blank(), axis.ticks.y = element_blank(), axis.line.y = element_blank(),
        panel.grid.major.y = element_blank(),
        panel.grid.major.x = element_line(linewidth = 0.2, colour = "grey90"),
        plot.margin = margin(1, 2, 0.5, 0, "mm"))
YL <- c(min(filas$y) - 0.7, max(filas$y) + 1.5)
p_lab <- ggplot(filas, aes(y = y)) +
  geom_text(data = filas[cab == TRUE], aes(x = 0, label = etiqueta), hjust = 0,
            family = FUENTE, fontface = "bold", size = 7 * PT, colour = "grey10") +
  geom_text(data = filas[cab == FALSE], aes(x = 0.05, label = etiqueta), hjust = 0,
            family = FUENTE, size = 7 * PT, colour = "grey15") +
  geom_text(data = filas[cab == FALSE], aes(x = 0.97, label = format(n, big.mark = ",", trim = TRUE)),
            hjust = 1, family = FUENTE, size = 6.5 * PT, colour = "grey50") +
  txt(x = 0.97, y = max(filas$y) + 0.9, label = "farms", hjust = 1, size = 6.5 * PT,
      colour = "grey50", fontface = "italic") +
  scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
  scale_y_continuous(expand = c(0, 0)) + coord_cartesian(ylim = YL) +
  theme_void(base_family = FUENTE) + theme(plot.margin = margin(1, 0, 0.5, 0.5, "mm"))
p_het <- p_lab + p_het + plot_layout(widths = c(0.85, 1))
guardar_figura(p_het, "fig_heterogeneidad", ancho_mm = 85, alto_mm = 80)

# -----------------------------------------------------------------------------
# 4. fig_descomposicion: barra al 100 % de la brecha decil superior - mediana
# -----------------------------------------------------------------------------
dc <- fread(file.path(TAB, "12_descomposicion.csv"))
brecha <- dc[componente == "gap", b]
n_dc <- dc[componente == "gap", n]
COMP <- c("Genetics", "Feeding", "Management", "Services", "Herd size", "Territory and round", "Unexplained")
COL_C <- setNames(c(OKABE_ITO[5], OKABE_ITO[1], OKABE_ITO[3], OKABE_ITO[7], OKABE_ITO[6],
                    OKABE_ITO[2], "grey88"), COMP)
dc <- dc[match(COMP, componente), .(comp = componente, pct = pct_brecha)]
dc[, `:=`(fin = cumsum(pct), ini = cumsum(pct) - pct)][, centro := (ini + fin) / 2]
dc[, lab := paste0(comp, "\n", formatC(pct, format = "f", digits = 1), "%")]
# Los tres segmentos anchos llevan su rótulo encima; los cuatro angostos, debajo
# y abiertos en abanico con una línea guía.
grande <- dc[comp %in% c("Genetics", "Territory and round", "Unexplained")]
chico <- dc[!comp %in% grande$comp]
chico[, xl := c(8, 20, 32, 44)]
Y0 <- 0; Y1 <- 1
p_dc <- ggplot() +
  geom_rect(data = dc, aes(xmin = ini, xmax = fin, ymin = Y0, ymax = Y1, fill = comp),
            colour = "white", linewidth = 0.25, show.legend = FALSE) +
  scale_fill_manual(values = COL_C) +
  geom_text(data = grande, aes(centro, Y1 + 0.15, label = lab), vjust = 0, lineheight = 0.9,
            family = FUENTE, size = 7 * PT, colour = "grey10") +
  geom_segment(data = chico, aes(x = centro, xend = centro, y = Y0, yend = Y0 - 0.25),
               linewidth = 0.25, colour = "grey40") +
  geom_segment(data = chico, aes(x = centro, xend = xl, y = Y0 - 0.25, yend = Y0 - 0.55),
               linewidth = 0.25, colour = "grey40") +
  geom_text(data = chico, aes(xl, Y0 - 0.62, label = lab), vjust = 1, lineheight = 0.9,
            family = FUENTE, size = 7 * PT, colour = "grey10") +
  scale_x_continuous(limits = c(0, 100), expand = c(0, 0)) +
  scale_y_continuous(limits = c(-1.45, 1.75), expand = c(0, 0)) +
  labs(caption = sprintf(paste0("Gap in log milk yield, top decile vs median band (45th-55th percentile): ",
                                "%.2f log points; top-decile farms produce %.1f times as much milk per cow.\n",
                                "n = %s farms, 2022-2025."),
                         brecha, exp(brecha), format(n_dc, big.mark = ","))) +
  theme_void(base_family = FUENTE) +
  theme(plot.caption = element_text(size = 6.5, colour = "grey30", hjust = 0,
                                    margin = margin(t = 0.5, unit = "mm")),
        plot.caption.position = "plot",
        plot.margin = margin(1, 2, 1, 2, "mm"))
guardar_figura(p_dc, "fig_descomposicion", ancho_mm = 165, alto_mm = 40)

cat("listo:", paste(list.files(FIG, pattern = "^fig_(series|maduracion|heterogeneidad|descomposicion)\\.png$"),
                    collapse = " "), "\n")
