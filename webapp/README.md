# Visor de indicadores lecheros

Página estática que muestra los indicadores de la ENA por departamento y provincia. No necesita
servidor de aplicaciones ni base de datos: son dos GeoJSON y tres archivos. Pesa unos 640 KB en
total, Leaflet incluido, y funciona sin internet (el fondo de mapa es opcional y es lo único que
sale a la red).

## Levantarlo en local

```bash
cd webapp
python3 -m http.server 8787 --bind 127.0.0.1
```

Y abrir <http://127.0.0.1:8787>.

## Qué hay

```text
index.html              estructura y panel
style.css               estilos
app.js                  mapa, cortes por quintiles, leyenda y detalle
data/*.geojson          limites con los indicadores ya calculados
vendor/                 Leaflet 1.9.4, local
```

Los datos se regeneran con `Rscript R/05_territorio.R` desde la raíz del proyecto. Aquí no se
calcula nada: el visor solo pinta lo que R ya estimó con el diseño muestral.

## Por qué así y no con Google Earth Engine

Earth Engine sirve para procesar imágenes de satélite. Estos datos son una encuesta a productores
agregada por territorio: polígonos y un número por polígono. Una app de Earth Engine no podría
mostrarlos, viviría en `earthengine.app` y no en el dominio propio, y dependería de que la sesión
de Google siga activa. Shiny tampoco hace falta: obligaría a mantener un proceso de R vivo por
visitante en el VPS para algo que es un archivo estático.
