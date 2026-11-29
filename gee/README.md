# Visor en Google Earth Engine

La app muestra los indicadores lecheros de la ENA 2021-2025 por departamento y provincia, con
filtros combinables, resumen que se actualiza, leyenda por quintiles y detalle al hacer clic.

**El reparto de trabajo importa**: Earth Engine no hace inferencia con diseño muestral complejo, así
que las cifras las estima R (`R/05_territorio.R`) con el estrato, la unidad primaria y el factor de
expansión de cada ronda. Earth Engine solo las dibuja. Si alguien recalcula promedios dentro de
Earth Engine sobre estos polígonos, el resultado estará mal.

## Pasos

### 1. Subir los dos assets

En <https://code.earthengine.google.com>, pestaña **Assets** a la izquierda:

1. **NEW > Table Upload > Shape files**.
2. Elegir `gee/upload/leche_departamentos.zip` (25 polígonos, 177 campos, 67 KB).
3. En *Asset Name* poner `leche_departamentos`.
4. **Upload**. Tarda uno o dos minutos; aparece en la pestaña **Tasks**.
5. Repetir con `gee/upload/leche_provincias.zip` como `leche_provincias` (196 polígonos, 310 KB).

Earth Engine acepta shapefile, no GeoJSON; por eso van en zip con sus cuatro archivos dentro.

### 2. Pegar el script

1. Abrir un script nuevo en el Code Editor.
2. Pegar todo `gee/app_visor.js`.
3. Arriba del todo, revisar que `ASSET_DEP` y `ASSET_PROV` coincidan con la ruta real de los assets
   recién subidos. Se copia con el botón de la pestaña Assets. Por defecto apuntan a
   `projects/black-display-445217-p3/assets/...`.
4. **Run**. Debe cargar el mapa con el rendimiento lechero de todas las rondas.

### 3. Logo de la facultad

El logo no va como archivo suelto: Earth Engine solo muestra imágenes que son assets.

1. **NEW > Image Upload**, subir el PNG del escudo.
2. Copiar el id del asset y ponerlo en `ASSET_LOGO`, arriba del script.

Si se deja vacío, la app funciona igual y no muestra logo.

### 4. Publicar

**Apps > NEW APP**, nombre y descripción, y *Publish*. Queda en
`https://<usuario>.projects.earthengine.app/view/<nombre>`.

## Qué tiene la app

| Parte | Qué hace |
|---|---|
| Territorio | cambia entre departamento (25) y provincia (196) |
| Ronda | cada año de 2021 a 2025, o las cinco juntas |
| Departamento | acota el mapa a uno solo y hace zoom |
| Indicador | 13 indicadores, de rendimiento a destino de la leche |
| Qué significa | explica el indicador elegido y cómo leerlo |
| Resumen | territorios, encuestados, productores y litros estimados, promedio, máximo y mínimo con su nombre |
| Leyenda | cinco clases por quintiles, recalculadas con lo que se está mostrando |
| Detalle | clic en el mapa: los 13 indicadores de ese territorio con su intervalo al 95 % |
| Aviso de muestra | los territorios con menos de 30 encuestados salen con borde rojo |

Las cinco clases son capas separadas, así que se pueden apagar desde el control de capas del mapa.

## Los 13 indicadores

Rendimiento lechero, vacas en producción, precio de venta, inseminación artificial, reproductores
mejorados, alguna técnica genética, buenas prácticas de ordeño, almacenamiento de forraje, alimento
balanceado, registros de producción, rotación de pastoreo, destino a venta y destino a derivados.

El nombre corto de cada campo del shapefile está en `DICCIONARIO_CAMPOS.md`.

## Regenerar los datos

```bash
Rscript R/05_territorio.R    # estima los indicadores con el diseño muestral
Rscript R/06_gee_export.R    # arma los shapefiles de gee/upload/
```

Y volver a subir los assets (Earth Engine no los actualiza solo).
