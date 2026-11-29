# Estructura común de los proyectos de leche (14 a 18)

Fecha: 28 de noviembre de 2026, hora de Lima (UTC-5).
Autor: VILCA SOLORZANO, Richar Andre (código 221181), EP Ingeniería Estadística e Informática, UNA Puno.

Los proyectos siguen la misma estructura para que cualquiera pueda reproducirlos de punta a punta.

```text
NN.-Nombre/
  README.md              qué es el proyecto, cómo se reproduce, en qué estado está
  data/
    README.md            qué hay en cada subcarpeta y de dónde vino
    raw/                 COPIA de los módulos del INEI que usa este paper. Solo lectura.
      MANIFEST.tsv       archivo, encuesta, año, módulo, tamaño, sha256, ruta de origen
    external/            otras fuentes: clima, límites, censo, altitud. Con su MANIFEST.tsv
    processed/           lo que generan los scripts. Se puede borrar y regenerar
  R/                     scripts numerados en el orden en que se corren: 00_, 01_, 02_...
  src/                   Python solo si hace falta (por ejemplo, extraer clima de Earth Engine)
  results/
    tables/              CSV y .tex que entran al manuscrito
    figures/             PNG y PDF a 600 dpi
    logs/                salida de cada corrida (sessionInfo incluido)
  manuscript/            LaTeX del artículo, sin revista elegida todavía
    main.tex, sections/, references.bib, figures -> enlaces a results/figures
  docs/                  planteamiento, diccionario de variables, decisiones, literatura
```

## Reglas

1. **Los datos crudos no se tocan.** `data/raw/` es una copia del caché central
   `/mnt/discoD/Research-Dev/AUP_Papers/datos/inei_microdatos/` y queda en solo lectura. Nunca se
   mueve ni se borra nada del caché central.
2. **Todo sale de un script.** Ninguna cifra del manuscrito se escribe a mano: viene de un archivo de
   `results/tables/`.
3. **Cada script empieza con una cabecera** en español: qué hace, qué lee, qué escribe y cuánto tarda.
   Los comentarios explican el porqué, no repiten el código.
4. **Inferencia con el diseño muestral** de cada ronda (estrato, UPM y factor de expansión), con las
   equivalencias de `14.-PeruDairy_Genetics_Yield_ENA/docs/REPORTE_PARA_FAPERU.md`.
5. **Semilla fija** y `sessionInfo()` guardado en `results/logs/`.
6. **Un solo punto de entrada**: `R/00_run_all.R` corre todo en orden.
7. **Cuidado térmico**: como máximo 4 núcleos en paralelo (2 en los proyectos 16 a 18, porque corren a la vez que otros).
8. Manuscrito en inglés (revista internacional), documentación y comentarios en español.
