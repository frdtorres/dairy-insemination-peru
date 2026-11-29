# Datos del Paper 1 (ENA 2014-2025)

Fecha: 28 de noviembre de 2026, hora de Lima (UTC-5).

## `raw/` — copia de los microdatos del INEI (solo lectura)

Copia (`cp`, nunca `mv`) del caché central
`/mnt/discoD/Research-Dev/AUP_Papers/datos/inei_microdatos/ENA/<año>/`, solo con los módulos que usa
el paper, para las 11 rondas 2014-2019 y 2021-2025 (no hubo ENA 2020). Se conserva la misma
estructura de carpetas del INEI (`<año>/<NNN>-ModuloNNNN/...`) para que la búsqueda de archivos
por patrón de `R/00_setup.R` elija exactamente el mismo archivo que en la primera versión. Las
copias duplicadas del caché en formatos alternativos (`2016/STATA`, `2016/SPSS`, `2024/CSV`,
`2024/SPSS`) no se copiaron. Los `.zip` tampoco: solo su contenido ya descomprimido.

| Módulo | Qué trae | Archivos | Tamaño |
|---|---|---|---|
| 100 | Carátula, identificación, años en la actividad, superficie; desde 2023, `CARATULA` con latitud y longitud del segmento | 118 | 2 068 MB |
| 400A | Inventario por especie, muertes y causas (2022+), reproductores, vacunación | 71 | 982 MB |
| 400B | Subproductos: leche (producción, vacas, destino, precio y valor de la venta) | 41 | 191 MB |
| 500AB | Prácticas pecuarias, mejoramiento genético y años desde la adopción | 41 | 227 MB |
| 700 | Capacitación y asistencia técnica | 41 | 784 MB |
| 800 | Asociatividad | 41 | 185 MB |
| 900 | Crédito (no existe en 2021) | 38 | 140 MB |
| ESPACIAL | BD espacial 2014-2018: coordenadas y altitud del conglomerado | 14 | 13 MB |
| docs | Cuestionarios y ficha técnica de cada ronda (los diccionarios van dentro de cada módulo) | 30 | 65 MB |
| **Total** | 124 archivos de datos más PDFs | 435 | **4,66 GB** |

`raw/MANIFEST.tsv` tiene una fila por archivo: ruta, encuesta, año, módulo, tamaño, sha256 y ruta
de origen. El sha256 se verificó contra el original al copiar. Toda la carpeta quedó con
`chmod -R a-w`: si un script intenta escribir ahí, falla.

Para comprobar la integridad:

```bash
cd data/raw && tail -n +2 MANIFEST.tsv | awk -F'\t' '{print $6"  "$1}' | sha256sum -c --quiet
```

## `external/` — otras fuentes (con `external/MANIFEST.tsv`)

- `altitud/altitud_srtm_puntos.csv`: elevación SRTM 30 m (`USGS/SRTMGL1_003`, Google Earth Engine,
  proyecto `black-display-445217-p3`) en 38 304 puntos: los conglomerados 2014-2018 (para validar
  contra la altitud del INEI: correlación 0,9996, diferencia absoluta mediana 8 m) y los segmentos
  2023-2025 de la carátula (el INEI no publica su altitud). Lo genera `src/gee/altitud_srtm.py`.
- `geo/ig_distrito.geojson`: límites distritales del INEI, copia del caché central
  (`datos/inei_microdatos/GEO`); solo lo usa el visor territorial (`R/05_`, `R/06_`).

## `processed/` — se puede borrar y regenerar con `Rscript R/00_run_all.R`

| Archivo | Script | Contenido |
|---|---|---|
| `leche_productor.csv` | 01 | una fila por unidad agropecuaria con leche de vaca y ronda |
| `practicas_productor.csv` | 02 | prácticas del 500AB y años de adopción |
| `leche_practicas.csv` | 03 | unión 400B + 500AB |
| `indicadores_territorio.csv` | 05 | indicadores por departamento y provincia (visor) |
| `covariables_productor.csv` | 07 | controles de los capítulos 100, 400A, 500AB, 700, 800, 900 |
| `altitud_conglomerado_ine.csv` | 07 | altitud del INEI por conglomerado, 2014-2018 |
| `puntos_para_srtm.csv` | 07 | entrada de la extracción SRTM |
| `base_analitica.csv` | 08 | base de estimación del paper |

## Advertencias sobre el dato

- Hay coordenadas solo en 2014-2018 (conglomerado) y 2023-2025 (segmento; en 2025 redondeadas a
  dos decimales, unos 1,1 km). Para 2019, 2021 y 2022 la altitud es la mediana distrital de los
  puntos medidos en otras rondas.
- Los CSV del INEI (capítulos 800 y 900 desde 2021) pierden los ceros a la izquierda de `NSEGM`,
  `ID_PROD` y `UA`; por eso `07_` y `08_` unen con una clave numérica.
- La ronda 2019 no tiene ningún productor con menos de 360 litros al año (ver
  `results/tables/14_diagnostico_2019.csv`).
