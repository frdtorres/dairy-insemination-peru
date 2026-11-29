# =============================================================================
# 21_diagrama_flujo.R
# Diagrama del flujo de procesamiento (figura de métodos), dibujado en TikZ.
#
# Qué lee  : results/tables/flujo_datos.csv (registros en cada paso y ronda,
#            de R/16_flujo_datos.R).
# Qué escribe: src/tikz/cifras_flujo.tex (macros con las cifras del diagrama) y
#            results/figures/fig_workflow.{pdf,eps,png,tiff}.
# Por qué  : las cifras del diagrama salen del mismo CSV que la tabla del flujo,
#            así no hay números escritos a mano en la figura.
# Requiere : pdflatex con standalone, tikz, fontawesome5, helvet, sansmath;
#            pdftoppm y ImageMagick para PNG y TIFF a 600 dpi.
# =============================================================================

flujo <- read.csv("results/tables/flujo_datos.csv", colClasses = c(paso = "character"))
suma <- function(p, anios = NULL) {
  d <- flujo[flujo$paso == p, ]
  if (!is.null(anios)) d <- d[d$anio %in% anios, ]
  sum(d$registros)
}
miles <- function(x) formatC(x, big.mark = ",", format = "d")

cifras <- c(
  filascapb   = miles(suma("01")),
  productores = miles(suma("02")),
  enlazados   = miles(suma("03")),
  diseno      = miles(suma("04")),
  analitica   = miles(suma("06")),
  modeloA     = miles(suma("08")),
  modeloB     = miles(suma("09")),
  adoptantes  = miles(suma("10")),
  altitud     = miles(suma("11")),
  rondas      = length(unique(flujo$anio[flujo$paso == "02" & flujo$registros > 0]))
)

macros <- sprintf("\\newcommand{\\cf%s}{%s}", names(cifras), cifras)
writeLines(c("% Generado por R/21_diagrama_flujo.R desde results/tables/flujo_datos.csv. No editar.",
             macros), "src/tikz/cifras_flujo.tex")

# Compila el diagrama y exporta en los formatos de la revista.
dir_tikz <- "src/tikz"
# Se compila dentro de src/tikz para que \input{cifras_flujo.tex} encuentre el archivo.
dir_proyecto <- getwd()
setwd(dir_tikz)
system2("pdflatex", c("-interaction=nonstopmode", "-halt-on-error", "fig_workflow.tex"),
        stdout = FALSE)
setwd(dir_proyecto)
pdf <- file.path(dir_tikz, "fig_workflow.pdf")
stopifnot(file.exists(pdf))
file.copy(pdf, "results/figures/fig_workflow.pdf", overwrite = TRUE)
system2("pdftops", c("-eps", pdf, "results/figures/fig_workflow.eps"))
system2("pdftoppm", c("-r", "600", "-png", "-singlefile", pdf, "results/figures/fig_workflow"))
system2("magick", c("results/figures/fig_workflow.png", "-compress", "lzw",
                    "results/figures/fig_workflow.tiff"))
print(cifras)
