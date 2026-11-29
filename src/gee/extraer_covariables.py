"""Covariables ambientales por provincia desde Google Earth Engine.

Para cada campaña agropecuaria (julio de y-1 a junio de y, que es el periodo de
referencia de la ENA) y cada provincia del Peru saca:

  altitud          media y desviacion, SRTM 30 m
  ndvi             NDVI medio de la temporada de lluvias (enero a abril), MODIS
  lluvia           acumulado de la campaña, CHIRPS
  heladas          dias con temperatura minima bajo cero, ERA5-Land

Se usa el limite provincial ya simplificado que genera R/05_territorio.R, asi
que el codigo de union es el ubigeo de cuatro digitos y no hay que cruzar
nombres.

Salida: data/processed/covariables_provincia.csv
"""

import csv
import json
import pathlib
import sys

import ee

PROYECTO = "black-display-445217-p3"
RAIZ = pathlib.Path(__file__).resolve().parents[2]
CAPA = RAIZ / "webapp" / "data" / "provincias.geojson"
SALIDA = RAIZ / "data" / "processed" / "covariables_provincia.csv"
CAMPANAS = [2021, 2022, 2023, 2024, 2025]


def provincias():
    """Lee la capa local y la sube como coleccion, solo con el codigo."""
    capa = json.loads(CAPA.read_text())
    feats = []
    for f in capa["features"]:
        cod = f["properties"]["cod"]
        feats.append(ee.Feature(ee.Geometry(f["geometry"]), {"cod": cod}))
    return ee.FeatureCollection(feats)


def covariables(anio):
    """Imagen con una banda por covariable para la campaña que cierra en anio."""
    inicio = ee.Date(f"{anio - 1}-07-01")
    fin = ee.Date(f"{anio}-06-30")

    srtm = ee.Image("USGS/SRTMGL1_003").select("elevation").rename("altitud")

    ndvi = (ee.ImageCollection("MODIS/061/MOD13Q1")
            .filterDate(f"{anio}-01-01", f"{anio}-04-30")
            .select("NDVI").mean().multiply(0.0001).rename("ndvi"))

    lluvia = (ee.ImageCollection("UCSB-CHG/CHIRPS/DAILY")
              .filterDate(inicio, fin).select("precipitation")
              .sum().rename("lluvia"))

    era = (ee.ImageCollection("ECMWF/ERA5_LAND/DAILY_AGGR")
           .filterDate(inicio, fin).select("temperature_2m_min"))
    heladas = era.map(lambda im: im.lt(273.15)).sum().rename("heladas")
    tmin = era.mean().subtract(273.15).rename("tmin")

    return srtm.addBands([ndvi, lluvia, heladas, tmin])


def main():
    ee.Initialize(project=PROYECTO)
    zonas = provincias()
    print(f"provincias: {zonas.size().getInfo()}")

    filas = []
    for anio in CAMPANAS:
        img = covariables(anio)
        red = (ee.Reducer.mean()
               .combine(ee.Reducer.stdDev(), sharedInputs=True))
        r = img.reduceRegions(collection=zonas, reducer=red, scale=1000,
                              tileScale=4)
        datos = r.getInfo()["features"]
        for f in datos:
            p = f["properties"]
            filas.append({
                "ccpp": p.get("cod"),
                "campana": anio,
                "altitud": p.get("altitud_mean"),
                "altitud_sd": p.get("altitud_stdDev"),
                "ndvi": p.get("ndvi_mean"),
                "lluvia": p.get("lluvia_mean"),
                "heladas": p.get("heladas_mean"),
                "tmin": p.get("tmin_mean"),
            })
        print(f"campaña {anio}: {len(datos)} provincias")

    SALIDA.parent.mkdir(parents=True, exist_ok=True)
    with SALIDA.open("w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=list(filas[0].keys()))
        w.writeheader()
        w.writerows(filas)
    print(f"escrito {SALIDA} con {len(filas)} filas")


if __name__ == "__main__":
    sys.exit(main())
