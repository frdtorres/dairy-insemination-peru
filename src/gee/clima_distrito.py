"""NDVI de estación seca (MODIS) y días de helada (ERA5-Land) por distrito y ronda.

Qué hace : para cada ronda de la ENA (2014-2019, 2021-2025) y cada distrito del
           Perú calcula, sobre el periodo de referencia de 12 meses que precede
           al trabajo de campo (julio del año anterior a junio del año de la
           ronda):
             ndvi_seco   NDVI medio de julio a octubre del año anterior
                         (estación seca andina), MOD13Q1 v061, 250 m
             heladas     días con temperatura mínima a 2 m bajo 0 °C,
                         ERA5-Land DAILY_AGGR (~9 km), promedio del distrito
Lee      : data/processed/distritos_ee.geojson (límites del INEI simplificados a
           ~500 m por R/07_covariables.R)
Escribe  : data/external/clima/clima_distrito_ronda.csv y su fila en
           data/external/MANIFEST.tsv
Tarda    : unos 10 minutos

Se corre con:
  ../06.-TiticacaTransparency_S2Landsat/.venv/bin/python -I src/gee/clima_distrito.py
"""

import csv
import datetime
import hashlib
import json
import pathlib

import ee

PROYECTO = "black-display-445217-p3"
RAIZ = pathlib.Path(__file__).resolve().parents[2]
CAPA = RAIZ / "data" / "processed" / "distritos_ee.geojson"
SALIDA = RAIZ / "data" / "external" / "clima" / "clima_distrito_ronda.csv"
MANIFEST = RAIZ / "data" / "external" / "MANIFEST.tsv"
RONDAS = [2014, 2015, 2016, 2017, 2018, 2019, 2021, 2022, 2023, 2024, 2025]
LOTE = 400


def distritos():
    capa = json.loads(CAPA.read_text())
    return [ee.Feature(ee.Geometry(f["geometry"]), {"ubigeo": f["properties"]["ubigeo"]})
            for f in capa["features"]]


def imagen(anio):
    ndvi = (ee.ImageCollection("MODIS/061/MOD13Q1")
            .filterDate(f"{anio - 1}-07-01", f"{anio - 1}-10-31")
            .select("NDVI").mean().multiply(0.0001).rename("ndvi_seco"))
    era = (ee.ImageCollection("ECMWF/ERA5_LAND/DAILY_AGGR")
           .filterDate(f"{anio - 1}-07-01", f"{anio}-07-01").select("temperature_2m_min"))
    heladas = era.map(lambda im: im.lt(273.15)).sum().rename("heladas")
    return ndvi.addBands(heladas.resample("bilinear"))


def sha256(ruta):
    h = hashlib.sha256()
    with ruta.open("rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def actualizar_manifest(ruta):
    cab = ["archivo", "fuente", "producto", "fecha_extraccion", "tamano_bytes", "sha256", "nota"]
    filas = []
    if MANIFEST.exists():
        with MANIFEST.open(encoding="utf-8") as f:
            filas = list(csv.DictReader(f, delimiter="\t"))
    rel = str(ruta.relative_to(RAIZ / "data" / "external"))
    filas = [r for r in filas if r["archivo"] != rel]
    filas.append({"archivo": rel, "fuente": "Google Earth Engine, proyecto " + PROYECTO,
                  "producto": "MODIS/061/MOD13Q1 NDVI (jul-oct del año anterior); ECMWF/ERA5_LAND/DAILY_AGGR temperature_2m_min < 0 C (jul año anterior - jun)",
                  "fecha_extraccion": datetime.date.today().isoformat(),
                  "tamano_bytes": str(ruta.stat().st_size), "sha256": sha256(ruta),
                  "nota": "media por distrito INEI; escala 1 km (NDVI) y 5 km (heladas); src/gee/clima_distrito.py"})
    with MANIFEST.open("w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=cab, delimiter="\t")
        w.writeheader()
        for r in filas:
            w.writerow({k: r.get(k, "") for k in cab})


def main():
    ee.Initialize(project=PROYECTO)
    feats = distritos()
    print(f"Distritos: {len(feats)}")
    filas = []
    for anio in RONDAS:
        img = imagen(anio)
        for i in range(0, len(feats), LOTE):
            fc = ee.FeatureCollection(feats[i:i + LOTE])
            n = img.select("ndvi_seco").reduceRegions(fc, ee.Reducer.mean(), scale=1000).getInfo()["features"]
            h = img.select("heladas").reduceRegions(fc, ee.Reducer.mean(), scale=5000).getInfo()["features"]
            hd = {f["properties"]["ubigeo"]: f["properties"].get("mean") for f in h}
            for f in n:
                u = f["properties"]["ubigeo"]
                filas.append([anio, u, f["properties"].get("mean"), hd.get(u)])
        print(f"  ronda {anio}: listo")
    SALIDA.parent.mkdir(parents=True, exist_ok=True)
    with SALIDA.open("w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(["anio", "ubigeo", "ndvi_seco", "heladas"])
        w.writerows(filas)
    actualizar_manifest(SALIDA)
    print(f"Escrito {SALIDA}")


if __name__ == "__main__":
    main()
