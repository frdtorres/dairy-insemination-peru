# Estado del proyecto y cómo continuarlo

Actualizado el 27 de noviembre de 2026, hora de Lima (UTC-5).

Carpeta raíz: `/mnt/discoD/Research-Dev/AUP_Papers/14.-PeruDairy_Genetics_Yield_ENA/`

## 1. Qué es esto

Dos cosas que comparten los mismos datos:

1. **Un paper** sobre los retornos del mejoramiento genético en la ganadería lechera familiar del
   Perú, con las once rondas de la ENA. Planteamiento completo en `docs/PLANTEAMIENTO.md`.
2. **Un visor de mapas** de los indicadores lecheros por departamento y provincia. Hay dos
   versiones: una propia en `webapp/` y una para Google Earth Engine en `gee/`.

El tema lo eligió el usuario: vacuno, leche y genética. Quedaron descartados de forma explícita la
anemia y la agricultura general, por estar saturados de publicaciones ahora mismo.

## 2. Lo que ya está hecho y verificado

### El dato

- 66 828 registros de productores de leche de vaca en las once rondas de la ENA (2014-2019 y
  2021-2025), de 9 156 en 2025 a 4 442 en 2022, en 1 129 distritos el último año.
- La unión del capítulo 400B con el 500AB sale al 100 % en las once rondas.
- Toda la producción viene en litros, sin unidades mezcladas.

### El hallazgo que ordena el paper

En tres de las cuatro rondas con antigüedad declarada, quien adoptó la inseminación artificial hace
uno o dos años **no rinde más** que quien no la adoptó; el diferencial aparece desde el tercer año.
En 2025, 1 308 litros por vaca con IA contra 911 sin ella. Figura en
`results/figures/fig1_dosis_ia.png`.

### Los quiebres de la ENA

Están en `docs/REPORTE_PARA_FAPERU.md`, que es el reporte para que la librería faperu los absorba.
El más importante: **el estrato muestral no es `ESTRATO` antes de 2023** (viene vacío en el 98 % de
las filas en 2014-2019 y no existe en 2021-2022; el bueno es `DOMINIO`), y las filas sin estrato
son exactamente las empresas, que son otro marco muestral.

### El pipeline

```bash
export FAPERU_CACHE=/mnt/discoD/Research-Dev/AUP_Papers/datos/inei_microdatos
Rscript R/01_base_leche.R        # capitulo 400B -> productores de leche
Rscript R/02_practicas.R         # capitulo 500AB -> genetica, alimentacion, manejo
Rscript R/03_descriptivos.R      # union, diseño muestral y estimaciones
Rscript R/04_figuras.R           # figuras a 600 dpi
Rscript R/05_territorio.R        # indicadores por territorio (tarda unos 6 minutos)
Rscript R/06_gee_export.R        # shapefiles para Earth Engine
python3 src/generar_app_autocontenida.py   # version del visor con los datos dentro
```

Todo corre y está verificado. `R/05_territorio.R` es el lento: estima 13 indicadores por 6 cortes
de año y 2 niveles territoriales, cada uno con su diseño muestral.

## 3. El visor

### Versión propia, lista y probada

```bash
cd webapp && python3 -m http.server 8787 --bind 127.0.0.1
```

Abre en <http://127.0.0.1:8787>. Pesa 656 KB con Leaflet incluido y funciona sin internet.

### Versión de Earth Engine, publicada

**URL pública**: <https://black-display-445217-p3.projects.earthengine.app/view/leche-genetica-peru>

Publicada el 27 de noviembre de 2026 desde `gee/app_visor.js` (código sin comentarios). Assets en
`projects/black-display-445217-p3/assets/` (`leche_departamentos`, `leche_provincias`,
`logo_finesi`), con lectura pública porque la app los necesita. El logo de la barra superior es
`gee/upload/logo_cabecera_app.png` (escudo de finesi.pe + texto), subido en la pestaña LOGO de la app.
Mejoras frente a la app de referencia: filtros que se aplican solos, territorio resaltado al hacer
clic, gráfico 2021-2025 con IC 95 % y leyenda con aviso de muestra chica.

Para actualizarla: pegar `gee/app_visor.js` en el Code Editor (abrir con
`?project=black-display-445217-p3`), Run, **Apps > clic en el id de la app > Overwrite with current
contents of editor > Update**.

Los assets se subieron sin el diálogo manual: Python lee los shapefiles y los exporta con
`Export.table.toAsset`. Desde la sesión de Chrome con la extensión de Claude sí se puede operar el
Code Editor, así que lo del apartado 5 ya no aplica.

#### Notas de la versión anterior

El usuario decidió que se haga en Earth Engine porque el ingeniero Fred Torres quiere que se haga
en ese software. Es un requisito de persona, no una necesidad técnica: la app de referencia
(<https://testincuna.projects.earthengine.app/view/gis2025>) no usa ninguna imagen de satélite,
usa Earth Engine solo como hosting de una capa vectorial.

**Reparto que importa**: Earth Engine no hace inferencia con diseño muestral complejo. Las cifras
las estima R; Earth Engine solo las dibuja. Quien recalcule promedios dentro de Earth Engine sobre
esos polígonos obtendrá un resultado equivocado.

Hay dos caminos, los dos listos:

| Archivo | Cómo se usa |
|---|---|
| `gee/app_visor_autocontenido.js` | **El más simple.** 503 KB con los datos dentro. Se pega entero en el Code Editor y se le da Run. No hay que subir ningún asset. |
| `gee/app_visor.js` + `gee/upload/*.zip` | Más limpio y más rápido al cargar. Hay que subir los dos shapefiles como assets (Assets > NEW > Table Upload) y ajustar `ASSET_DEP` y `ASSET_PROV`. |

Pasos detallados en `gee/README.md`. Diccionario de campos en `gee/DICCIONARIO_CAMPOS.md`.

Para publicar: **Apps > NEW APP**, nombre y descripción, Publish.

Proyecto de Earth Engine del usuario: `black-display-445217-p3`, credenciales ya válidas. El
entorno con `earthengine-api` está en `../06.-TiticacaTransparency_S2Landsat/.venv`.

### El logo

El escudo de la FINESI está bajado de <https://finesi.pe/es> y guardado en:

- `assets/logo/finesi.svg` (vectorial, el original del sitio)
- `assets/logo/finesi_512.png` (512 px, fondo transparente)
- `gee/upload/logo_finesi.png` (256 px, fondo blanco, listo para Earth Engine)

En Earth Engine el logo no se puede poner como archivo suelto: hay que subirlo con
**Assets > NEW > Image Upload** y pegar el id del asset en la variable `ASSET_LOGO`, que ya está
preparada arriba del script. Si se deja vacía, la app funciona igual sin logo.

## 4. Lo que quedó pendiente

| Pendiente | Nota |
|---|---|
| Informe LaTeX de una cara | Para el curso de Estadística Espacial (docente Ing. Fred Torres Cruz). Autor: VILCA SOLORZANO, Richar Andre, código 221181, EP Ingeniería Estadística e Informática, UNA Puno. Directo y sencillo, con captura de la app y su URL. |
| La estimación del paper | Modelo de log-rendimiento con efectos fijos de distrito y año, descomposición de la brecha y retorno en soles. El planteamiento ya lo detalla. |
| Covariables ambientales | `src/gee/extraer_covariables.py` está escrito y **sin ejecutar**: saca NDVI, lluvia de CHIRPS, días de helada de ERA5-Land y altitud de SRTM por provincia. Es para la tercera pregunta del paper, la de si la genética aguanta donde el forraje es el límite. |
| Confirmar la ronda 2019 | Su primer cuartil de producción triplica al de 2018 y 2021 con las mismas vacas. Hay que revisar el periodo de referencia en su ficha técnica antes de usarla en la tendencia. |
| Llevar el reporte a faperu | `docs/REPORTE_PARA_FAPERU.md` tiene la tabla de equivalencias lista para `fa_design()`. |
| r-universe | `install.packages("faperu", repos = "https://andre031222.r-universe.dev")` todavía no funciona. Hace falta un repo público `Andre031222/andre031222.r-universe.dev` con un `packages.json`. |

## 5. Sobre automatizar el navegador

El usuario quería que la app se publicara automáticamente desde su Chrome con la sesión de Google
abierta. No se pudo, y la razón es concreta: **desde Chrome 136 el navegador rechaza la depuración
remota (`--remote-debugging-port`) cuando se usa el perfil por defecto**, por seguridad. Se
comprobó: Chrome 156 arranca con el flag pero no abre el puerto.

Las salidas posibles, si se quiere intentar de nuevo:

1. Lanzar Chrome con un `--user-data-dir` aparte. Entonces sí abre el puerto, pero ese perfil
   empieza sin la sesión de Google y hay que iniciar sesión una vez dentro de él.
2. Usar un servidor MCP de navegador (Chrome DevTools MCP o Playwright MCP) en la configuración de
   Claude Code, que gestiona esto por su cuenta.
3. Hacerlo a mano, que para pegar un archivo y darle a Publish son dos minutos.

Se descartó copiar el perfil del usuario a otra carpeta por ser invasivo.

## 6. Datos, código y resultados del Paper 1 (28-29 de noviembre de 2026)

Sección agregada por el agente de datos y código. No reemplaza lo anterior.

### Datos

- `data/raw/ENA/<año>/`: copia (cp) de los módulos 100, 400A, 400B, 500AB, 700, 800, 900, BD espacial
  2014-2018 y carátula con coordenadas 2023-2025, más cuestionarios y ficha técnica de cada ronda.
  435 archivos, 4,66 GB, solo lectura, con `data/raw/MANIFEST.tsv` (sha256 verificado contra el
  caché). El caché central no se tocó.
- `data/external/`: altitud SRTM en 38 304 puntos (valida contra el INEI: r = 0,9996, error
  mediano 8 m), NDVI de estación seca y días de helada por distrito y ronda (20 790 filas), y los
  límites distritales del INEI. Todo con `data/external/MANIFEST.tsv`.
- Los resultados de la primera versión (`01_*` a `05_*`) se reprodujeron byte a byte leyendo de
  `data/raw`.

### Código

`R/00_run_all.R` corre todo (01 a 19, más 20 y 21 del coordinador). Scripts nuevos: 07
(covariables), 08 (base analítica), 09 (diferencial), 10 (maduración, AIPW, GPS, dosis-respuesta),
11 (heterogeneidad), 12 (descomposición y RIF), 13 (retorno en soles), 14 (robustez, cohortes,
diagnóstico 2019), 15 y 19 (figuras), 16 (flujo de datos), 17 (escribe `results/RESULTADOS.md`),
18 (bosques causales con grf). Python: `src/gee/altitud_srtm.py` y `src/gee/clima_distrito.py`.

### Lo que dicen los resultados (cifras con EE en `results/RESULTADOS.md`)

- Diferencial condicional de la IA con efectos fijos de distrito y año: 23 % sin ponderar,
  30 % ponderado; AIPW en tratados 30 % (EE 0,047 en log). Bosque causal en tratados: 39 %.
- Maduración: con efectos fijos sin ponderar el tramo de 0-2 años no difiere de cero (5 %,
  EE 0,037) y el salto al tramo 3-5 es significativo (0,147, EE 0,043). Ponderado, el 0-2 sale 20 %
  con EE grande (p = 0,07) y el GPS multinomial lo da en 26 % significativo: **el "cero en los dos
  primeros años" no es robusto a todos los estimadores; lo robusto es que el diferencial crece con
  los años**. Antiguos contra recientes, solo adoptantes: +23 % (EE 0,042) sin ponderar, +19 %
  (p = 0,06) ponderado. Bosque por tramo: 0-2 años 21 % no significativo; 3-5, 6-10 y 11+ entre
  37 % y 46 %.
- Heterogeneidad: mayor diferencial sobre 3 500 m; el forraje almacenado no cambia el de la IA
  (p de igualdad 0,74) pero sí el de reproductores en la versión ponderada. Puno no difiere del
  resto en IA. La calibración del bosque no detecta heterogeneidad del efecto de la IA.
- Brecha decil superior - mediana: la genética explica 8,6 % (EE 1,8), el territorio 15 %; 70 %
  queda sin explicar por los observables.
- Retorno bruto: unos 245 L por vaca y año, S/ 373 por vaca (precio medio S/ 1,52 por litro).
  Sin costo de la inseminación: la ENA no lo trae.

### Problemas encontrados y resueltos

- La ronda 2019 no tiene productores con menos de 360 L/año; su ficha técnica mantiene el periodo
  de referencia de 12 meses, así que el salto parece un filtro de captura. Se excluye en robustez.
- Los CSV del INEI pierden ceros de NSEGM, ID_PROD y UA: unión con clave numérica.
- 700 y 800 vienen codificados 1 = sí, 2 = no: se recodificaron a 0/1.
- `mclapply` se colgaba con OpenBLAS/OpenMP multihilo: el bootstrap fija un hilo antes de bifurcar.
- `multi_arm_causal_forest` no identifica el tramo 0-2 (propensión 0): se usó un bosque por tramo
  con efecto en tratados; el multi-brazo queda como diagnóstico.

### Pendiente

- Costo de la inseminación y del reproductor (fuente externa) para el retorno neto.
- Discutir en el manuscrito que las cohortes sintéticas (`14_cohortes.csv`) son ruidosas por el
  amontonamiento de años en 5, 10, 15 y 20 y no muestran un abandono claro.
- Depositar datos derivados y código en un repositorio para la declaración de datos de la revista.

## Estado al 29 de noviembre de 2026: manuscrito para Information Processing in Agriculture

- Revista: Information Processing in Agriculture (requisitos en `docs/REVISTA_IPA.md`).
- Manuscrito: `manuscript/main.tex` (elsarticle, referencias numéricas), 49 páginas en formato
  preprint, 61 referencias, 11 figuras y 10 tablas en el cuerpo más apéndice. Compila sin errores;
  `check_style.py` limpio; resumen de 246 palabras; 5 highlights de 85 caracteres o menos.
- Autores: Richar Andre Vilca-Solorzano (correspondencia, 72535253@est.unap.edu.pe, UNA Puno) y
  Fred Torres-Cruz (UNALM). Declaración de IA corta, fijada por el autor.
- Figuras de envío: `manuscript/figures_submission/` (Figure_1 a Figure_11 y Figure_A1 a A3, con
  `INDICE.tsv`). Diagrama del flujo en TikZ (`src/tikz/`, `R/21_diagrama_flujo.R`) y mapa nacional
  (`R/20_mapa_peru.R`).
- Pendiente antes de enviar: repositorio con DOI (Zenodo) para código y datos derivados; fecha en
  la carta. Ya hechos: resumen gráfico (`R/22_resumen_grafico.R`,
  `manuscript/figures_submission/Graphical_abstract.*`) y visor recapturado a 4 000 x 2 500 px
  (`src/capturar_visor.mjs`).
