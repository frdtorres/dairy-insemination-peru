# =============================================================================
# 22_resumen_grafico.R
# Resumen gráfico (graphical abstract) para Information Processing in Agriculture.
#
# Qué lee  : results/tables/10_tramos.csv (diferencial por años de uso de la IA),
#            results/figures/fig_mapa_peru.png (panel a, rendimiento por provincia) y
#            manuscript/tables_prelim/cifras.tex (cifras del texto, de scripts/cifras.py).
# Qué escribe: src/tikz/ga_tramos.dat, src/tikz/ga_mapa.png y
#            results/figures/graphical_abstract.{pdf,eps,png,tiff}
# Requisitos de la revista: horizontal, al menos 1 328 px de ancho, legible a 13 cm.
#            Se dibuja a 130 mm de ancho con letra de 7 pt o más.
# =============================================================================

tr <- read.csv("results/tables/10_tramos.csv")
orden <- c("0-2", "3-5", "6-10", "11+")
serie <- function(mod) {
  d <- tr[tr$tec == "AI" & tr$modelo == mod, ]
  d <- d[match(orden, d$tramo), ]
  data.frame(x = seq_along(orden), y = d$efecto_pct, lo = d$ic_inf_pct, hi = d$ic_sup_pct)
}
fe <- serie("AI, FE")
fw <- serie("AI, FE weighted")
dat <- data.frame(x = fe$x, fe = fe$y, fe_lo = fe$y - fe$lo, fe_hi = fe$hi - fe$y,
                  fw = fw$y, fw_lo = fw$y - fw$lo, fw_hi = fw$hi - fw$y)
write.table(round(dat, 2), "src/tikz/ga_tramos.dat", row.names = FALSE, quote = FALSE)
# Valores de las barras del resumen gráfico (efectos fijos, en %).
writeLines(c("% Generado por R/22_resumen_grafico.R desde results/tables/10_tramos.csv. No editar.",
             sprintf("\\newcommand{\\ga%s}{%.1f}", c("A", "B", "C", "D"), dat$fe)),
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
