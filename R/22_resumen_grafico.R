# =============================================================================
# 22_resumen_grafico.R
# Resumen gráfico (graphical abstract) para Information Processing in Agriculture.
#
# Qué lee  : results/tables/25_gps_tramos_distrito.csv (IPWRA por años de uso de la IA),
#            results/figures/fig_mapa_peru.png (panel a, rendimiento por provincia) y
#            manuscript/tables_prelim/cifras.tex (cifras del texto, de scripts/cifras.py).
# Qué escribe: src/tikz/ga_valores.tex, src/tikz/ga_mapa.png y
#            results/figures/graphical_abstract.{pdf,eps,png,tiff}
# Requisitos de la revista: horizontal, al menos 1 328 px de ancho, legible a 13 cm.
#            Se dibuja a 130 mm de ancho con letra de 7 pt o más.
# =============================================================================

# Las barras muestran el IPWRA binario por tramo con efectos fijos de distrito (la
# estimación principal por años de uso); los triángulos, el mismo estimador con
# departamento, para que se vea cuánto sube el diferencial con un control territorial grueso.
tr <- read.csv("results/tables/25_gps_tramos_distrito.csv")
orden <- c("0-2", "3-5", "6-10", "11+")
serie <- function(g) {
  d <- tr[tr$geo == g, ]
  d[match(orden, d$tramo), ]
}
dis <- serie("ubigeo")
dep <- serie("depto_cod")
dat <- data.frame(tramo = orden, dis = dis$efecto_pct, lo = dis$ic_inf_pct, hi = dis$ic_sup_pct,
                  dep = dep$efecto_pct)
L <- function(pref, v) sprintf("\\newcommand{\\ga%s%s}{%.1f}", pref, c("A", "B", "C", "D"), v)
writeLines(c("% Generado por R/22_resumen_grafico.R desde results/tables/25_gps_tramos_distrito.csv. No editar.",
             L("", dat$dis), L("Lo", dat$lo), L("Hi", dat$hi), L("Dep", dat$dep)),
           "src/tikz/ga_valores.tex")

# Panel a del mapa nacional, recortado para usarlo como miniatura.
system2("magick", c("results/figures/fig_mapa_peru.png", "-crop", "50%x100%+0+0", "+repage",
                    "-gravity", "NorthWest", "-chop", "250x300", "+repage",  # quita la letra del panel
                    "-trim", "+repage", "-resize", "1400x", "src/tikz/ga_mapa.png"))

dir_proyecto <- getwd()
setwd("src/tikz")
system2("pdflatex", c("-interaction=nonstopmode", "-halt-on-error", "graphical_abstract.tex"),
        stdout = FALSE)
setwd(dir_proyecto)
pdf <- "src/tikz/graphical_abstract.pdf"
stopifnot(file.exists(pdf))
file.copy(pdf, "results/figures/graphical_abstract.pdf", overwrite = TRUE)
system2("pdftops", c("-eps", pdf, "results/figures/graphical_abstract.eps"))
system2("pdftoppm", c("-r", "600", "-png", "-singlefile", pdf, "results/figures/graphical_abstract"))
system2("magick", c("results/figures/graphical_abstract.png", "-compress", "lzw",
                    "results/figures/graphical_abstract.tiff"))
print(dat)
