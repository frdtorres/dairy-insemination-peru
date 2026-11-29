# =============================================================================
# 04_figuras.R  Figuras descriptivas (primera versión)
# -----------------------------------------------------------------------------
# Qué hace : figura 1, rendimiento medio por tramo de años con IA y ronda;
#            (la serie de rendimiento y adopción pasó a fig_series, R/15_figuras_paper.R).
#            Estilo de R/estilo_figuras.R: PDF y EPS vectoriales, PNG y TIFF a 1000 dpi, inglés.
# Lee      : data/processed/leche_practicas.csv
# Escribe  : results/figures/fig1_dosis_ia (.pdf .eps .png .tiff)
# Tarda    : unos 20 segundos
# =============================================================================

source("R/00_setup.R")
suppressMessages({library(survey); library(ggplot2)})
options(survey.lonely.psu = "adjust")

d <- fread(file.path(OUT, "leche_practicas.csv"))
lim <- d[!is.na(rend), quantile(rend, c(0.01, 0.99), na.rm = TRUE)]
d[, rend_rec := fifelse(rend >= lim[1] & rend <= lim[2], rend, NA_real_)]

# Solo la muestra de personas naturales entra al diseño: las empresas (CODIGO 2)
# son otro marco y el INEI no les publica estrato en ninguna ronda.
diseno <- function(dt) {
  dt <- dt[!is.na(factor) & factor > 0 & !is.na(estrato) & estrato != ""]
  svydesign(ids = ~upm, strata = ~estrato, weights = ~factor, data = dt, nest = TRUE)
}

# Estilo común obligatorio (docs/GUIA_FIGURAS_TABLAS.md)
source("R/estilo_figuras.R")
guardar <- function(p, nombre, w = ANCHO$doble, h = 75) guardar_figura(p, nombre, ancho_mm = w, alto_mm = h)
tema <- theme_paper() + theme(panel.grid.major.x = element_blank(), legend.position = "bottom")

# Figura 1: rendimiento por años desde la adopcion de la inseminacion artificial
d[, ia_tramo := cut(ia_anios, breaks = c(-1, 0, 2, 5, 10, 100),
                    labels = c("None", "1-2", "3-5", "6-10", "11+"))]
d[gen_ia == 0, ia_tramo := "None"]

f1dat <- rbindlist(lapply(2022:2025, function(y) {
  dt <- d[anio == y & !is.na(rend_rec) & !is.na(ia_tramo)]
  m <- svyby(~rend_rec, ~ia_tramo, diseno(dt), svymean, na.rm = TRUE)
  data.table(anio = y, tramo = factor(as.character(m$ia_tramo),
             levels = c("None", "1-2", "3-5", "6-10", "11+")),
             media = m$rend_rec, ee = m$se,
             n = dt[, .N, by = ia_tramo][match(as.character(m$ia_tramo), as.character(ia_tramo))]$N)
}))

f1 <- ggplot(f1dat, aes(tramo, media)) +
  geom_errorbar(aes(ymin = media - 1.96 * ee, ymax = media + 1.96 * ee),
                width = 0.15, colour = "grey45") +
  geom_point(size = 1.9, colour = "grey10") +
  # n de cada tramo, debajo de los puntos, para leer la precisión
  geom_text(aes(y = 380, label = paste0("n=", format(n, big.mark = ",", trim = TRUE))), size = 1.9,
            family = FUENTE, colour = "grey35") +
  facet_wrap(~anio, nrow = 1) +
  labs(x = "Years since adoption of artificial insemination",
       y = expression("Milk yield (L cow"^-1*" yr"^-1*")")) +
  tema
guardar(f1, "fig1_dosis_ia")

# Figura 2: las series de rendimiento y adopción por ronda pasaron a
# fig_series (R/15_figuras_paper.R), que las dibuja desde 03_rendimiento.csv y
# 03_adopcion_leche.csv. fig2a/fig2b viejas quedan en results/figures/archive_v1/.
cat("figuras en", FIG, ":", paste(list.files(FIG, pattern = "\\.png$"), collapse = " "), "\n")
