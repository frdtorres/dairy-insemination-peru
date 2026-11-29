"""Altitud SRTM (30 m) en los puntos de muestreo de la ENA, desde Earth Engine.

Qué hace : lee los puntos que arma R/07_covariables.R (conglomerados 2014-2018
           con la altitud del INEI, y segmentos 2023-2025 de la carátula) y
           extrae la elevación de USGS/SRTMGL1_003 en cada punto. Los puntos
           2014-2018 sirven para validar la extracción contra la altitud que
           publica el INEI; los de 2023-2025 son la altitud que el INEI no
           publica.
Lee      : data/processed/puntos_para_srtm.csv
Escribe  : data/external/altitud/altitud_srtm_puntos.csv
           data/external/MANIFEST.tsv (añade o reemplaza la fila del archivo)
Tarda    : uno o dos minutos (lotes de 2 000 puntos)

Se corre con el entorno que ya tiene earthengine-api y credenciales válidas:
  ../06.-TiticacaTransparency_S2Landsat/.venv/bin/python -I src/gee/altitud_srtm.py
"""

import csv
import datetime
import hashlib
import pathlib

import ee

PROYECTO = "black-display-445217-p3"
RAIZ = pathlib.Path(__file__).resolve().parents[2]
ENTRADA = RAIZ / "data" / "processed" / "puntos_para_srtm.csv"
SALIDA = RAIZ / "data" / "external" / "altitud" / "altitud_srtm_puntos.csv"
MANIFEST = RAIZ / "data" / "external" / "MANIFEST.tsv"
LOTE = 2000


def leer_puntos():
    with ENTRADA.open(encoding="utf-8") as f:
        return list(csv.DictReader(f))


def extraer(puntos):
    """Muestrea SRTM en cada punto. Escala 30 m, el pixel nativo del producto."""
    srtm = ee.Image("USGS/SRTMGL1_003").select("elevation")
    salida = {}
    for i in range(0, len(puntos), LOTE):
        lote = puntos[i:i + LOTE]
        fc = ee.FeatureCollection([
            ee.Feature(ee.Geometry.Point([float(p["lon"]), float(p["lat"])]),
                       {"id_punto": int(p["id_punto"])})
            for p in lote
        ])
        res = srtm.reduceRegions(collection=fc, reducer=ee.Reducer.first(), scale=30)
        for f in res.getInfo()["features"]:
            pr = f["properties"]
            salida[int(pr["id_punto"])] = pr.get("first")
        print(f"  {min(i + LOTE, len(puntos))} de {len(puntos)} puntos")
    return salida


def sha256(ruta):
    h = hashlib.sha256()
    with ruta.open("rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def actualizar_manifest(ruta):
    filas = []
    cab = ["archivo", "fuente", "producto", "fecha_extraccion", "tamano_bytes", "sha256", "nota"]
    if MANIFEST.exists():
        with MANIFEST.open(encoding="utf-8") as f:
            filas = [r for r in csv.DictReader(f, delimiter="\t")]
    rel = str(ruta.relative_to(RAIZ / "data" / "external"))
    filas = [r for r in filas if r["archivo"] != rel]
    filas.append({
        "archivo": rel,
        "fuente": "Google Earth Engine, proyecto " + PROYECTO,
        "producto": "USGS/SRTMGL1_003 (elevation, 30 m)",
        "fecha_extraccion": datetime.date.today().isoformat(),
        "tamano_bytes": str(ruta.stat().st_size),
        "sha256": sha256(ruta),
        "nota": "elevacion en los puntos de data/processed/puntos_para_srtm.csv (R/07_covariables.R)",
    })
    with MANIFEST.open("w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=cab, delimiter="\t")
        w.writeheader()
        for r in filas:
            w.writerow({k: r.get(k, "") for k in cab})


def main():
    ee.Initialize(project=PROYECTO)
    puntos = leer_puntos()
    print(f"Puntos leidos: {len(puntos)}")
    alt = extraer(puntos)
    SALIDA.parent.mkdir(parents=True, exist_ok=True)
    with SALIDA.open("w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(["id_punto", "anio", "ubigeo", "upm", "lat", "lon", "fuente", "alt_srtm"])
        for p in puntos:
            w.writerow([p["id_punto"], p["anio"], p["ubigeo"], p["upm"], p["lat"], p["lon"],
                        p["fuente"], alt.get(int(p["id_punto"]))])
    actualizar_manifest(SALIDA)
    print(f"Escrito {SALIDA}")


if __name__ == "__main__":
    main()
