"""Genera las cinco figuras del artículo con matplotlib.

Lee: los CSV de results/tables/ que usa cada script (ver su cabecera).
Escribe: results/figures/{fig_series,fig_maduracion,fig_heterogeneidad,
fig_descomposicion,fig_dosis}.{pdf,eps,png,tiff}.

Uso: python src/figuras_py/todo.py
"""
import importlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import comun as C  # noqa: E402

FIGURAS = ["fig_series", "fig_maduracion", "fig_dosis", "fig_heterogeneidad",
           "fig_descomposicion"]

if __name__ == "__main__":
    for nombre in FIGURAS:
        modulo = importlib.import_module(nombre)
        C.guardar(modulo.fig, nombre)
