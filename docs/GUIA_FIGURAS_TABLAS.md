# Guía obligatoria de figuras, mapas y tablas (proyectos 14 a 18)

Fecha: 28 de noviembre de 2026, hora de Lima (UTC-5).
Objetivo: que cada figura y tabla esté al nivel de una revista Q1-Q2. Base: skill
`redaccion-cientifica-clasica` (§4.5), que es del autor y es la regla de redacción de estos papers.

## 1. Cómo se hacen

- Todo gráfico se hace con `R/estilo_figuras.R` (`source("R/estilo_figuras.R")`): tema
  `theme_paper()` o `theme_mapa()`, paletas, capas de mapa y `guardar_figura()`.
- `guardar_figura()` exporta **PDF vectorial, PNG y TIFF a 600 dpi** con el tamaño final de
  impresión: una columna 90 mm, doble columna 190 mm (Elsevier; se ajusta cuando se elija revista).
- Letra Liberation Sans (métricas de Arial) a **6,5-8 pt en el tamaño final**. Nunca escalar la
  figura en LaTeX para agrandarla o achicarla: se genera al ancho real.
- Ejemplo de referencia aprobado: `docs/ejemplo_mapa_estilo.png` (valores simulados).

## 2. Gráficos

1. **Nada de gráficos por defecto.** Se elige la forma que lleva el argumento:
   - grupos: puntos con intervalo (dot-and-whisker) o barras con intervalo;
   - valores pareados: dumbbell o pendiente;
   - distribuciones: raincloud o violín con puntos;
   - muchos subgrupos: paneles pequeños (small multiples);
   - relaciones: curvas con banda de confianza;
   - mapas de calor solo para valores densos y comparables.
2. Paletas seguras para daltonismo: Okabe-Ito (categorías), viridis/mako/cividis (continuas),
   divergentes centradas en cero cuando hay signo.
3. Siempre con **intervalo de confianza o error estándar** cuando la cifra viene de muestra.
4. Ejes con unidades ("Milk yield (L cow⁻¹ yr⁻¹)"), sin título dentro de la figura (va en la leyenda
   del LaTeX), sin bordes ni fondos innecesarios.
5. **Mirar cada figura** después de generarla (abrir el PNG): nada de textos encimados, leyendas
   cortadas ni glifos que falten. Si algo se encima, se corrige antes de seguir.

## 3. Mapas reales del Perú

Todo mapa debe ser un mapa de verdad, no polígonos sueltos:

1. **Límites oficiales del INEI** (`ig_departamento.geojson`, `ig_distrito.geojson`), copiados a
   `data/external/` con su MANIFEST.
2. **Contexto geográfico**: países vecinos en gris (Natural Earth), océano Pacífico y
   **Lago Titicaca como agua**, rotulados en cursiva (`capa_rotulos()`).
3. **Nombres, no códigos**: departamentos, provincias, distritos o ciudades con su nombre
   (`etiquetas_nombres()`, `capa_ciudades()`), sin encimarse. Nunca mostrar ubigeos.
4. **Flecha del norte y barra de escala** en todo mapa (`elementos_mapa()`).
5. **Mapa de ubicación** del Perú con el área resaltada, fuera del área de datos
   (`con_ubicacion()`), en mapas regionales como Puno.
6. **Proyección**: UTM 18S (EPSG 32718) para el país, UTM 19S (EPSG 32719) para Puno.
   Coordenadas geográficas en los bordes.
7. Distritos sin dato en gris claro y dicho en la leyenda; distritos con muestra chica marcados.
8. Leyenda con unidades y cortes legibles; si los cortes son por cuantiles, decirlo.

## 4. Tablas

1. Solo líneas horizontales (`booktabs`): `\toprule`, `\midrule`, `\bottomrule`.
2. Unidades en el encabezado; **mismo número de decimales por columna**; separador de miles.
3. Error estándar entre paréntesis debajo del coeficiente; estrellas solo si la revista las pide;
   n, efectos fijos, tipo de error y R² al pie de la tabla.
4. Nota al pie que dice fuente, ponderación y diseño muestral.
5. Generadas por script (CSV más `.tex`), nunca escritas a mano. `threeparttable` para las notas.

## 5. Leyendas (captions)

Dicen qué se muestra, qué significan los símbolos y el n. No interpretan.
Ejemplo: "Milk yield by district, Puno, 2023-2025. Spatial Fay-Herriot estimates (L cow⁻¹ yr⁻¹).
Grey: no sample. Thick lines: provincial boundaries. n = 3,328 dairy producers."

## 6. Redacción (skill del autor)

- Estilo sobrio de artículos publicados hasta 2022; voz activa; pasado para lo que hicimos.
- Evitar las palabras que marca `check_style.py` (crucial, novel, furthermore, comprehensive...).
- Cada referencia con DOI verificado (`fetch_bib.py`).
- Antes de dar por terminado un manuscrito: `python3 ~/.claude/skills/redaccion-cientifica-clasica/scripts/check_style.py manuscript/main.tex`.

## 7. Diagramas y estilo de ejes (añadido el 29/11/2026)

- **Diagramas** (flujo de procesamiento, arquitectura): en LaTeX con TikZ, clase `standalone`
  (un PDF por figura), íconos vectoriales `fontawesome5`, tipografía `helvet` + `sansmath`,
  librerías `positioning`, `fit`, `backgrounds`, `arrows.meta`, `shadows.blur`. Cajas con sombra
  suave, zonas punteadas por etapa, paleta Okabe-Ito. Las cifras se leen de un CSV con un script
  (ejemplo: `src/tikz/fig_workflow.tex` + `R/21_diagrama_flujo.R`), nunca a mano.
- **Ejes** de 0,6 pt solo a la izquierda y abajo, sin marco arriba ni a la derecha; guías
  horizontales tenues (ya en `theme_paper()`).
- Exportación: PDF vectorial con fuentes incrustadas, EPS, y PNG/TIFF (LZW) a 600 dpi o más.
- Mirar cada render y corregir hasta que no haya textos encimados, cortes de palabra ni flechas cruzadas.
