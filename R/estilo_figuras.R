# =============================================================================
# estilo_figuras.R
# Estilo común de figuras, mapas y tablas para los proyectos de leche (14 a 18).
#
# Qué hace : define el tema gráfico, las paletas, el guardado (PDF/EPS, 1000 dpi) y las
#            capas base de los mapas reales del Perú (países vecinos, lago
#            Titicaca, límites del INEI, norte, escala, nombres y mapa de ubicación).
# Qué lee  : límites del INEI en data/external/ o, si no están, del caché central
#            datos/inei_microdatos/GEO (solo lectura); países y lagos de Natural Earth.
# Qué escribe: nada por sí mismo; lo usan los scripts con source("R/estilo_figuras.R").
# Reglas   : las de docs/GUIA_FIGURAS_TABLAS.md (skill redaccion-cientifica-clasica §4.5).
# =============================================================================

suppressPackageStartupMessages({
  library(ggplot2)
  library(sf)
  library(ggspatial)
  library(ggrepel)
  library(patchwork)
  library(scales)
})

# Liberation Sans tiene las mismas métricas que Arial: cumple el pedido de
# Helvetica/Arial de las revistas sin depender de fuentes con licencia.
FUENTE <- "Liberation Sans"

# Anchos de columna en mm. Se elige el de la revista cuando esté decidida;
# mientras tanto se usa Elsevier.
ANCHO <- list(una = 90, doble = 190, springer_una = 84, springer_doble = 174)

# Paleta Okabe-Ito: segura para daltonismo, para categorías (hasta 8).
OKABE_ITO <- c("#E69F00", "#56B4E9", "#009E73", "#F0E442",
               "#0072B2", "#D55E00", "#CC79A7", "#000000")

# Colores fijos de los mapas.
COL_MAPA <- list(agua = "#cfe3ef", vecinos = "#ececec", borde = "grey35",
                 borde_fino = "grey70", sin_dato = "grey88")

# CRS de trabajo: UTM 18S para el país, UTM 19S para Puno y el sur andino.
CRS_PERU <- 32718
CRS_PUNO <- 32719

theme_paper <- function(base_size = 8) {
  theme_minimal(base_size = base_size, base_family = FUENTE) +
    theme(
      plot.title = element_blank(),            # el título va en la leyenda del LaTeX
      axis.title = element_text(size = base_size),
      axis.text = element_text(size = base_size - 1, colour = "grey20"),
      panel.grid.minor = element_blank(),
      # Solo guías horizontales tenues; los ejes van como líneas de 0,6 pt
      # (0,21 mm) a la izquierda y abajo, sin marco arriba ni a la derecha.
      panel.grid.major.x = element_blank(),
      panel.grid.major.y = element_line(linewidth = 0.2, colour = "grey90"),
      axis.line = element_line(linewidth = 0.21, colour = "grey15"),
      axis.ticks = element_line(linewidth = 0.21, colour = "grey15"),
      axis.ticks.length = unit(1, "mm"),
      legend.title = element_text(size = base_size),
      legend.text = element_text(size = base_size - 1),
      legend.key.size = unit(3.5, "mm"),
      strip.text = element_text(size = base_size, face = "bold", hjust = 0),
      plot.margin = margin(2, 2, 2, 2, "mm")
    )
}

theme_mapa <- function(base_size = 8) {
  theme_paper(base_size) +
    theme(
      axis.title = element_blank(),
      axis.line = element_blank(),
      axis.ticks = element_blank(),
      panel.grid.major = element_line(linewidth = 0.15, colour = "grey80", linetype = "dotted"),
      panel.background = element_rect(fill = COL_MAPA$agua, colour = NA),
      panel.border = element_rect(fill = NA, colour = "grey40", linewidth = 0.3),
      legend.position = "right"
    )
}

# Guarda la figura con lo que pide Information Processing in Agriculture
# (docs/REVISTA_IPA.md): PDF y EPS vectoriales con fuentes incrustadas, y PNG y
# TIFF a 1000 dpi (dibujos de líneas), al tamaño final de impresión para que la
# letra salga a 6,5-8 pt de verdad. Un archivo por figura.
DPI_RASTER <- 1000
guardar_figura <- function(p, nombre, ancho_mm = ANCHO$doble, alto_mm = 120,
                           carpeta = "results/figures") {
  dir.create(carpeta, showWarnings = FALSE, recursive = TRUE)
  base <- file.path(carpeta, nombre)
  ggsave(paste0(base, ".pdf"), p, width = ancho_mm, height = alto_mm, units = "mm",
         device = cairo_pdf)
  # EPS: cairo no maneja transparencias en PostScript; las rasteriza a 1000 dpi
  ggsave(paste0(base, ".eps"), p, width = ancho_mm, height = alto_mm, units = "mm",
         device = cairo_ps, fallback_resolution = DPI_RASTER)
  ggsave(paste0(base, ".png"), p, width = ancho_mm, height = alto_mm, units = "mm",
         dpi = DPI_RASTER, device = ragg::agg_png, bg = "white")
  ggsave(paste0(base, ".tiff"), p, width = ancho_mm, height = alto_mm, units = "mm",
         dpi = DPI_RASTER, device = ragg::agg_tiff, compression = "lzw", bg = "white")
  invisible(base)
}

# ---- Capas geográficas -------------------------------------------------------

ruta_geo <- function(archivo) {
  local <- file.path("data/external", archivo)
  if (file.exists(local)) return(local)
  file.path("/mnt/discoD/Research-Dev/AUP_Papers/datos/inei_microdatos/GEO", archivo)
}

leer_departamentos <- function() {
  st_read(ruta_geo("ig_departamento.geojson"), quiet = TRUE) |> st_make_valid()
}

leer_distritos <- function() {
  st_read(ruta_geo("ig_distrito.geojson"), quiet = TRUE) |> st_make_valid()
}

# Países vecinos y lagos de Natural Earth, para que el Perú no flote en blanco
# y el Titicaca se vea como agua.
leer_vecinos <- function() {
  rnaturalearth::ne_countries(scale = 50, returnclass = "sf",
                              continent = "South America") |> st_make_valid()
}

leer_lagos <- function() {
  rnaturalearth::ne_download(scale = 10, type = "lakes", category = "physical",
                             returnclass = "sf") |> st_make_valid()
}

# Mapa de ubicación: el Perú entero con el área de estudio resaltada.
mapa_ubicacion <- function(area, deps = leer_departamentos(), vecinos = leer_vecinos()) {
  caja <- st_as_sfc(st_bbox(st_transform(area, 4326)))
  ggplot() +
    geom_sf(data = vecinos, fill = COL_MAPA$vecinos, colour = "white", linewidth = 0.1) +
    geom_sf(data = deps, fill = "white", colour = COL_MAPA$borde_fino, linewidth = 0.1) +
    geom_sf(data = caja, fill = NA, colour = "#D55E00", linewidth = 0.5) +
    coord_sf(xlim = c(-81.5, -68.5), ylim = c(-18.5, 0.2), expand = FALSE) +
    theme_void() +
    theme(panel.background = element_rect(fill = COL_MAPA$agua, colour = "grey40",
                                          linewidth = 0.3))
}

# Elementos que todo mapa lleva: norte, escala y fuente.
elementos_mapa <- function(posicion_norte = "tr", posicion_escala = "bl") {
  list(
    annotation_north_arrow(location = posicion_norte, which_north = "true",
                           height = unit(7, "mm"), width = unit(5, "mm"),
                           pad_x = unit(2, "mm"), pad_y = unit(2, "mm"),
                           style = north_arrow_fancy_orienteering(text_family = FUENTE,
                                                                  text_size = 6)),
    annotation_scale(location = posicion_escala, width_hint = 0.25, text_cex = 0.55,
                     text_family = FUENTE, line_width = 0.4, height = unit(1.5, "mm"))
  )
}

# Etiquetas de nombres sin superponerse. Recibe un sf y la columna del nombre.
# Se usa stat = "sf_coordinates" para que las etiquetas se proyecten con el mismo
# CRS que coord_sf; si se calculan aparte, caen fuera de lugar.
etiquetas_nombres <- function(datos, columna, tamano = 2.2) {
  pts <- suppressWarnings(st_point_on_surface(datos))
  pts$nombre_etiqueta <- tools::toTitleCase(tolower(pts[[columna]]))
  geom_text_repel(data = pts, aes(geometry = geometry, label = nombre_etiqueta),
                  stat = "sf_coordinates", family = FUENTE, size = tamano,
                  colour = "grey10", bg.color = "white", bg.r = 0.12,
                  min.segment.length = 0.2, segment.size = 0.2, segment.colour = "grey40",
                  max.overlaps = 30, seed = 2026)
}

# Capitales de departamento y ciudades de referencia, para ubicar al lector.
CIUDADES <- data.frame(
  nombre = c("Lima", "Puno", "Juliaca", "Cusco", "Arequipa", "Cajamarca", "Ayacucho",
             "Huancayo", "Ayaviri", "Azángaro", "Ilave"),
  lon = c(-77.03, -70.02, -70.13, -71.97, -71.54, -78.51, -74.22, -75.21, -70.59, -70.20, -69.64),
  lat = c(-12.05, -15.84, -15.50, -13.53, -16.41, -7.16, -13.16, -12.07, -14.88, -14.91, -16.09)
) |> st_as_sf(coords = c("lon", "lat"), crs = 4326)

capa_ciudades <- function(nombres = CIUDADES$nombre, tamano = 2.3) {
  ciu <- CIUDADES[CIUDADES$nombre %in% nombres, ]
  list(
    geom_sf(data = ciu, shape = 21, size = 1.3, fill = "white", colour = "black", stroke = 0.4),
    geom_text_repel(data = ciu, aes(geometry = geometry, label = nombre),
                    stat = "sf_coordinates", family = FUENTE, size = tamano,
                    fontface = "bold", colour = "black", bg.color = "white", bg.r = 0.15,
                    min.segment.length = 0.1, segment.size = 0.25, nudge_y = 0.02,
                    seed = 2026)
  )
}

# Rótulos de países vecinos y cuerpos de agua, en cursiva y gris, para que el
# lector se ubique sin flechas ni códigos.
ROTULOS <- data.frame(
  texto = c("BOLIVIA", "CHILE", "BRAZIL", "ECUADOR", "COLOMBIA", "Lake Titicaca", "Pacific Ocean"),
  lon = c(-68.6, -69.6, -70.5, -78.8, -74.5, -69.45, -79.5),
  lat = c(-16.8, -18.0, -9.0, -2.0, -1.0, -15.75, -14.0)
) |> st_as_sf(coords = c("lon", "lat"), crs = 4326)

capa_rotulos <- function(textos = ROTULOS$texto, tamano = 2.4) {
  r <- ROTULOS[ROTULOS$texto %in% textos, ]
  geom_sf_text(data = r, aes(label = texto), family = FUENTE, size = tamano,
               fontface = "italic", colour = "grey35")
}

# Coloca el mapa de ubicación fuera del área del mapa, debajo de la leyenda,
# para no tapar territorio.
con_ubicacion <- function(p, area, ...) {
  p + inset_element(mapa_ubicacion(area, ...), left = 0.80, bottom = 0.02,
                    right = 1.00, top = 0.36, align_to = "full")
}

# ---- Tablas ------------------------------------------------------------------

# Formato de números para tablas: mismo número de decimales por columna,
# separador de miles fino. El error estándar va entre paréntesis debajo.
fmt_num <- function(x, dec = 2) formatC(x, format = "f", digits = dec, big.mark = ",")
fmt_ee <- function(x, dec = 2) paste0("(", fmt_num(x, dec), ")")
