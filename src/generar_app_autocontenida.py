"""Arma una version del visor de Earth Engine con los datos dentro del script.

Asi no hay que subir ningun asset: se pega un solo archivo en el Code Editor y
corre. La geometria va muy simplificada, que para un mapa nacional sobra.

Entrada : gee/mini_dep.geojson, gee/mini_prov.geojson,
          data/processed/indicadores_territorio.csv, gee/app_visor.js
Salida  : gee/app_visor_autocontenido.js
"""

import csv
import json
import pathlib

RAIZ = pathlib.Path(__file__).resolve().parents[1]
GEE = RAIZ / "gee"

ANIOS = ["todas", "2021", "2022", "2023", "2024", "2025"]
CODIGO = {"rend": "r", "ia": "i", "repr": "p", "gen": "g", "ordeno": "o",
          "forraje": "f", "balanceado": "b", "registros": "s", "rotacion": "t",
          "venta": "v", "deriv": "d", "vacas": "k", "precio": "c"}


def num(x, dec):
    if x in ("", "NA", None):
        return None
    try:
        v = round(float(x), dec)
    except ValueError:
        return None
    return int(v) if dec == 0 else v


def propiedades(nivel):
    """Un diccionario por codigo con todos los campos de todos los años."""
    filas = list(csv.DictReader((RAIZ / "data/processed/indicadores_territorio.csv").open()))
    salida = {}
    for f in filas:
        if f["nivel"] != nivel:
            continue
        suf = str(ANIOS.index(f["anio"]))
        cod = f["cod"].zfill(2 if nivel == "departamento" else 4)
        p = salida.setdefault(cod, {"cod": cod, "nombre": f["nombre"], "dep": cod[:2]})
        p["n" + suf] = num(f["n"], 0)
        p["pr" + suf] = num(f.get("productores"), 0)
        p["lt" + suf] = num(f.get("litros"), 0)
        for largo, corto in CODIGO.items():
            dec = 2 if largo in ("rend", "vacas", "precio") else 4
            v = num(f.get(largo), dec)
            if v is None:
                continue
            p[corto + suf] = v
            e = num(f.get("ee_" + largo), dec)
            if e is not None:
                p["e" + corto + suf] = e
    return salida


def geometria(archivo):
    g = json.loads((GEE / archivo).read_text())
    return [{"cod": f["properties"]["cod"], "g": f["geometry"]} for f in g["features"]]


def main():
    bloques = []
    for nivel, archivo, var in (("departamento", "mini_dep.geojson", "DEP"),
                                ("provincia", "mini_prov.geojson", "PROV")):
        geo = geometria(archivo)
        props = propiedades(nivel)
        for item in geo:
            item["p"] = props.get(item["cod"], {"cod": item["cod"], "nombre": item["cod"]})
        bloques.append(f"var {var} = " + json.dumps(geo, separators=(",", ":"),
                                                    ensure_ascii=False) + ";")
        faltan = [i["cod"] for i in geo if "r0" not in i["p"]]
        print(f"{nivel}: {len(geo)} poligonos, {len(faltan)} sin indicadores")

    app = (GEE / "app_visor.js").read_text()

    # Se reemplaza el bloque de assets por la construccion desde los datos locales
    inicio = app.index("// 1. ASSETS")
    fin = app.index("// 2. DEFINICIONES")
    nuevo = """// 1. DATOS INCRUSTADOS
// ===========================================================================
//
// No hay que subir ningun asset: la geometria y las cifras van aqui dentro.
// La geometria esta simplificada para que el script no pese; sirve para un
// mapa nacional, no para medir areas.
//
// Logo: Earth Engine solo muestra imagenes que son assets. Para ponerlo, subir
// gee/upload/logo_finesi.png con Assets > NEW > Image Upload y pegar su id.

var ASSET_LOGO = '';

__DATOS__

function construir(lista) {
  return ee.FeatureCollection(lista.map(function (item) {
    return ee.Feature(ee.Geometry(item.g, null, false), item.p);
  }));
}

var FC = {
  'Departamento': construir(DEP),
  'Provincia': construir(PROV)
};

// ===========================================================================
"""
    nuevo = nuevo.replace("__DATOS__", "\n\n".join(bloques))
    salida = app[:inicio] + nuevo + app[fin:]

    destino = GEE / "app_visor_autocontenido.js"
    destino.write_text(salida)
    print(f"escrito {destino.name}: {destino.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
