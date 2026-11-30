# =============================================================================
# 20_mapa_peru.R
# Mapa nacional del área de estudio: rendimiento lechero y adopción de la
# inseminación artificial por provincia: rendimiento 2021-2025 agrupado; IA 2022-2025
# (la ronda 2021 no preguntó por la IA, así que su cuota sale de 2022-2025).
#
# Qué lee  : data/processed/indicadores_territorio.csv (estimaciones con diseño
#            muestral, de R/05_territorio.R) y los límites distritales del INEI
#            (data/external/geo/ig_distrito.geojson), que se agregan a provincia.
# Qué escribe: results/figures/fig_mapa_peru.{pdf,eps,png,tiff}
# Tarda    : alrededor de 1 minuto.
# Reglas   : docs/GUIA_FIGURAS_TABLAS.md y docs/REVISTA_IPA.md. La revista pide que
#            el mapa muestre solo el área estudiada (el Perú) y no permite un mapa de
#            ubicación más grande, así que no lleva recuadro de ubicación.
# =============================================================================

source("R/estilo_figuras.R")

MIN_MUESTRA <- 30   # bajo este n la estimación provincial no es firme

ind <- read.csv("data/processed/indicadores_territorio.csv")
prov_ind <- subset(ind, nivel == "provincia" & anio == "todas")
prov_ind$cod <- sprintf("%04d", prov_ind$cod)

# Las provincias se arman uniendo distritos: el INEI no publica la capa provincial
# en el mismo marco, y así los bordes coinciden exactamente con los distritales.
dist <- st_read("data/external/geo/ig_distrito.geojson", quiet = TRUE) |> st_make_valid()
dist$cod <- paste0(dist$ccdd, dist$ccpp)
prov <- dist |>
  dplyr::group_by(cod, ccdd) |>
  dplyr::summarise(.groups = "drop") |>
  st_make_valid()
deps <- dist |>
  dplyr::group_by(ccdd) |>
  dplyr::summarise(.groups = "drop") |>
  st_make_valid()

prov <- dplyr::left_join(prov, prov_ind[, c("cod", "n", "rend", "ia")], by = "cod")
prov$chica <- !is.na(prov$n) & prov$n < MIN_MUESTRA

vecinos <- leer_vecinos()
lagos <- leer_lagos()

# Nombres de los departamentos, en mayúsculas pequeñas y gris, para ubicar sin códigos.
nombres_dep <- c("01" = "Amazonas", "02" = "Áncash", "03" = "Apurímac", "04" = "Arequipa",
                 "05" = "Ayacucho", "06" = "Cajamarca", "07" = "Callao", "08" = "Cusco",
                 "09" = "Huancavelica", "10" = "Huánuco", "11" = "Ica", "12" = "Junín",
                 "13" = "La Libertad", "14" = "Lambayeque", "15" = "Lima", "16" = "Loreto",
                 "17" = "Madre de Dios", "18" = "Moquegua", "19" = "Pasco", "20" = "Piura",
                 "21" = "Puno", "22" = "San Martín", "23" = "Tacna", "24" = "Tumbes",
                 "25" = "Ucayali")
deps$nombre <- nombres_dep[deps$ccdd]
deps_et <- deps[deps$ccdd != "07", ]   # el Callao es demasiado chico para rotularlo

caja <- st_bbox(st_transform(deps, CRS_PERU))

# Rótulos de escala nacional, ubicados a mano donde no tapan leyendas ni territorio.
# A esta escala el Titicaca es chico y su rótulo taparía Puno: se omite.
rotulos_nac <- data.frame(
  texto = c("ECUADOR", "COLOMBIA", "BRAZIL", "BOLIVIA", "Pacific\nOcean"),
  lon = c(-79.2, -71.6, -70.0, -68.9, -80.9),
  lat = c(-2.2, -0.9, -8.6, -15.8, -7.6)
) |> st_as_sf(coords = c("lon", "lat"), crs = 4326)

panel <- function(variable, titulo_leyenda, etiquetas, paleta, letra) {
  ggplot() +
    geom_sf(data = vecinos, fill = COL_MAPA$vecinos, colour = "white", linewidth = 0.2) +
    geom_sf(data = prov, aes(fill = .data[[variable]]), colour = "white", linewidth = 0.08) +
    geom_sf(data = prov[prov$chica, ], fill = NA, colour = "#C62828", linewidth = 0.3) +
    geom_sf(data = deps, fill = NA, colour = COL_MAPA$borde, linewidth = 0.25) +
    geom_sf(data = lagos, fill = COL_MAPA$agua, colour = "#7fa7c0", linewidth = 0.15) +
    geom_text_repel(data = suppressWarnings(st_point_on_surface(deps_et)),
                    aes(geometry = geometry, label = nombre), stat = "sf_coordinates",
                    family = FUENTE, size = 1.7, colour = "grey15", bg.color = "white",
                    bg.r = 0.12, min.segment.length = 0.3, segment.size = 0.15,
                    max.overlaps = 40, seed = 2026) +
    geom_sf_text(data = rotulos_nac, aes(label = texto), family = FUENTE, size = 1.9,
                 fontface = "italic", colour = "grey35") +
    paleta(name = titulo_leyenda, labels = etiquetas, na.value = COL_MAPA$sin_dato) +
    elementos_mapa(posicion_norte = "tr", posicion_escala = "bl") +
    coord_sf(crs = CRS_PERU, xlim = c(caja["xmin"] - 6e4, caja["xmax"] + 6e4),
             ylim = c(caja["ymin"] - 4e4, caja["ymax"] + 4e4), expand = FALSE) +
    labs(tag = letra) +
    theme_mapa(7) +
    theme(legend.position = "inside", legend.position.inside = c(0.02, 0.30),
          legend.justification = c(0, 0.5),
          legend.background = element_rect(fill = alpha("white", 0.85), colour = NA),
          legend.key.height = unit(5, "mm"), legend.key.width = unit(2.5, "mm"),
          plot.tag = element_text(face = "bold", size = 9))
}

p_rend <- panel("rend", "Milk yield,\n2021–2025\n(L cow⁻¹ yr⁻¹)", label_comma(),
                function(...) scale_fill_viridis_c(option = "mako", direction = -1, ...), "a")
p_ia <- panel("ia", "Producers using\nartificial\ninsemination,\n2022–2025 (%)",
              function(x) round(100 * x),
              function(...) scale_fill_viridis_c(option = "rocket", direction = -1, ...), "b")

fig <- p_rend + p_ia + plot_layout(ncol = 2)
guardar_figura(fig, "fig_mapa_peru", ancho_mm = ANCHO$doble, alto_mm = 128)
ggsave("results/figures/fig_mapa_peru.eps", fig, width = ANCHO$doble, height = 128,
       units = "mm", device = cairo_ps)

# Resumen para el texto de la leyenda (n de provincias, cuántas con muestra chica).
cat(sprintf("Provincias con estimación: %d; con menos de %d encuestados: %d; sin dato: %d\n",
            sum(!is.na(prov$n)), MIN_MUESTRA, sum(prov$chica), sum(is.na(prov$n))))
