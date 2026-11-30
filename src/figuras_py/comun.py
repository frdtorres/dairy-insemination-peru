"""Estilo común de las figuras del artículo (matplotlib).

Lee: nada por sí mismo; ofrece la ruta a results/tables/ (función tabla()).
Escribe: nada por sí mismo; guardar() exporta cada figura a results/figures/
como <nombre>.pdf (vectorial), .eps, .png (600 dpi) y .tiff (600 dpi, LZW).

Estilo: Liberation Sans (métricas de Arial) de 7 a 8 pt, fuentes TrueType
incrustadas (pdf.fonttype = 42), ejes de 0,6 pt sin borde superior ni derecho,
guías tenues y paleta Okabe-Ito. Ancho total: 165 mm (ancho de texto).
"""
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import pandas as pd  # noqa: E402
from matplotlib.colors import to_rgb  # noqa: E402
from PIL import Image  # noqa: E402

RAIZ = Path(__file__).resolve().parents[2]
TABLAS = RAIZ / "results" / "tables"
FIGURAS = RAIZ / "results" / "figures"

MM = 1 / 25.4
ANCHO = 165 * MM

# Paleta Okabe-Ito
AZUL = "#0072B2"
NARANJA = "#E69F00"
VERDE = "#009E73"
BERMELLON = "#D55E00"
ROSA = "#CC79A7"
CELESTE = "#56B4E9"
AMARILLO = "#F0E442"
GRIS = "#8C8C8C"
GRIS_CLARO = "#D9D9D9"
GRIS_OSCURO = "#404040"
TEXTO = "#222222"

plt.rcParams.update({
    "font.family": "sans-serif",
    "font.sans-serif": ["Liberation Sans", "Arial", "DejaVu Sans"],
    "font.size": 7,
    "axes.titlesize": 7.5,
    "axes.labelsize": 7,
    "xtick.labelsize": 7,
    "ytick.labelsize": 7,
    "legend.fontsize": 7,
    "axes.linewidth": 0.6,
    "axes.edgecolor": GRIS_OSCURO,
    "axes.labelcolor": TEXTO,
    "text.color": TEXTO,
    "xtick.color": GRIS_OSCURO,
    "ytick.color": GRIS_OSCURO,
    "xtick.major.width": 0.6,
    "ytick.major.width": 0.6,
    "xtick.major.size": 2.5,
    "ytick.major.size": 2.5,
    "xtick.major.pad": 2,
    "ytick.major.pad": 2,
    "axes.spines.top": False,
    "axes.spines.right": False,
    "axes.grid": False,
    "grid.color": "#E6E6E6",
    "grid.linewidth": 0.4,
    "lines.linewidth": 1.0,
    "legend.frameon": False,
    "legend.handlelength": 1.4,
    "legend.handletextpad": 0.4,
    "legend.columnspacing": 1.2,
    "legend.borderaxespad": 0.2,
    "pdf.fonttype": 42,
    "ps.fonttype": 42,
    "svg.fonttype": "none",
    "savefig.dpi": 600,
    "figure.dpi": 150,
})


def tabla(nombre):
    """Lee un CSV de results/tables/."""
    return pd.read_csv(TABLAS / nombre)


def claro(color, f=0.75):
    """Mezcla un color con blanco (sin transparencia, válido en EPS)."""
    r, g, b = to_rgb(color)
    return (r + (1 - r) * f, g + (1 - g) * f, b + (1 - b) * f)


def guias(ax, eje="y"):
    """Guías tenues detrás de los datos."""
    ax.grid(True, axis=eje, color="#E9E9E9", lw=0.4, zorder=0)
    ax.set_axisbelow(True)


def etiqueta(fig, ax, letra, dx=-0.0, dy=0.0, x=None, y=None):
    """Etiqueta de panel "(a)" en negrita pequeña, arriba a la izquierda."""
    pos = ax.get_position()
    xx = pos.x0 + dx if x is None else x
    yy = pos.y1 + dy if y is None else y
    fig.text(xx, yy, f"({letra})", fontsize=8, fontweight="bold",
             ha="left", va="bottom")


def titulo(ax, texto, x=0.0, y=1.0, **kw):
    """Título corto de panel en gris oscuro, alineado a la izquierda."""
    ax.text(x, y, texto, transform=ax.transAxes, fontsize=7.5,
            color=GRIS_OSCURO, fontweight="bold", ha="left", va="bottom", **kw)


def pct(v, dec=1):
    """Número con signo menos tipográfico."""
    s = f"{v:.{dec}f}"
    return s.replace("-", "−")


def guardar(fig, nombre):
    """Exporta PDF, EPS, PNG y TIFF (600 dpi, LZW) en results/figures/."""
    FIGURAS.mkdir(parents=True, exist_ok=True)
    base = FIGURAS / nombre
    fig.savefig(base.with_suffix(".pdf"))
    fig.savefig(base.with_suffix(".eps"))
    png = base.with_suffix(".png")
    fig.savefig(png, dpi=600, facecolor="white")
    with Image.open(png) as im:
        im.convert("RGB").save(base.with_suffix(".tiff"),
                               compression="tiff_lzw", dpi=(600, 600))
    ancho, alto = fig.get_size_inches() / MM
    plt.close(fig)
    print(f"{nombre}: {ancho:.0f} x {alto:.1f} mm")
    return ancho, alto
