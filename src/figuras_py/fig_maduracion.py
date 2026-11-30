"""Figura fig_maduracion: diferencial de la IA según años de uso, con control por departamento y por distrito.

Lee: results/tables/10_tramos.csv (efectos fijos de distrito sin ponderar y
     ponderados, n de adoptantes por tramo) y
     results/tables/25_gps_tramos_distrito.csv (IPWRA binario por tramo:
     filas geo = depto_cod con efectos fijos de departamento y geo = ubigeo
     con efectos fijos de distrito).
Escribe: results/figures/fig_maduracion.{pdf,eps,png,tiff}.

Un panel: diferencial (%) de los adoptantes de IA frente a no adoptantes por
tramo de años de uso, con IC 95 %. El IPWRA binario con distrito va grande en
azul y sus valores en la columna derecha; los otros tres estimadores (IPWRA
binario con departamento, efectos fijos de distrito sin ponderar y ponderados)
van como marcadores pequeños. La curva dosis-respuesta pasó al suplementario
(fig_dosis.py) porque no controla el territorio.
"""
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D

import comun as C

TRAMOS = ["0-2", "3-5", "6-10", "11+"]
tr = C.tabla("10_tramos.csv")
tr = tr[tr["tec"] == "AI"]
fe = tr[tr["modelo"] == "AI, FE"].set_index("tramo").loc[TRAMOS]
few = tr[tr["modelo"] == "AI, FE weighted"].set_index("tramo").loc[TRAMOS]
ipw = C.tabla("25_gps_tramos_distrito.csv")
ipw_dep = ipw[ipw["geo"] == "depto_cod"].set_index("tramo").loc[TRAMOS]
ipw_dis = ipw[ipw["geo"] == "ubigeo"].set_index("tramo").loc[TRAMOS]

fig = plt.figure(figsize=(C.ANCHO, 58 * C.MM))
Y0, Y1 = 0.17, 0.80
ax = fig.add_axes([0.17, Y0, 0.57, Y1 - Y0])

OTROS = [  # (tabla, color, marcador, desplazamiento vertical)
    (fe, C.VERDE, "s", -0.30),
    (few, C.NARANJA, "D", -0.12),
    (ipw_dep, C.BERMELLON, "^", 0.06),
]
D_PRINC = 0.26
XMIN, XMAX = -10, 60
ax.set_xlim(XMIN, XMAX)
ax.set_ylim(-0.5, len(TRAMOS) - 0.5)
ax.invert_yaxis()
ax.set_yticks([])
ax.spines["left"].set_visible(False)
ax.set_xticks([0, 10, 20, 30, 40, 50, 60])
C.guias(ax, "x")
ax.axvline(0, color=C.GRIS_OSCURO, lw=0.6, zorder=1)
for i in range(len(TRAMOS)):
    if i % 2 == 0:
        ax.axhspan(i - 0.5, i + 0.5, color="#F6F6F6", lw=0, zorder=0)

for tab, col, mk, dy in OTROS:
    for i, t in enumerate(TRAMOS):
        f = tab.loc[t]
        y = i + dy
        ax.plot([f["ic_inf_pct"], f["ic_sup_pct"]], [y, y], color=C.claro(col, 0.45),
                lw=0.7, zorder=2, solid_capstyle="butt")
        ax.plot(f["efecto_pct"], y, mk, ms=3.2, color=col, mec="white",
                mew=0.3, zorder=3)
for i, t in enumerate(TRAMOS):
    f = ipw_dis.loc[t]
    y = i + D_PRINC
    ax.plot([f["ic_inf_pct"], f["ic_sup_pct"]], [y, y], color=C.AZUL, lw=1.6,
            zorder=4, solid_capstyle="butt")
    ax.plot(f["efecto_pct"], y, "o", ms=5.4, color=C.AZUL, mec="white",
            mew=0.6, zorder=5)
ax.set_xlabel("Yield differential of AI adopters over non-adopters (%)")

# columnas tipo tabla: tramo y n a la izquierda; IPWRA con distrito a la derecha
tf = ax.get_yaxis_transform()  # x en ejes, y en datos
XLAB, XN, XVAL = -0.285, -0.04, 1.03
encab = -0.55
ax.text(XLAB, encab, "Years of\nAI use", transform=tf, ha="left", va="bottom",
        fontsize=7, fontweight="bold", color=C.GRIS_OSCURO, linespacing=0.95)
ax.text(XN, encab, "AI\nadopters", transform=tf, ha="right", va="bottom",
        fontsize=7, fontweight="bold", color=C.GRIS_OSCURO, linespacing=0.95)
ax.text(XVAL, encab, "IPWRA, district,\n% (95% CI)", transform=tf, ha="left",
        va="bottom", fontsize=7, fontweight="bold", color=C.AZUL,
        linespacing=0.95)
for i, t in enumerate(TRAMOS):
    f = ipw_dis.loc[t]
    ax.text(XLAB, i, t.replace("-", "–"), transform=tf, ha="left",
            va="center", fontsize=7)
    ax.text(XN, i, f"{int(f['n_tramo']):,}", transform=tf, ha="right",
            va="center", fontsize=7)
    ax.text(XVAL, i, f"{C.pct(f['efecto_pct'])}", transform=tf, ha="left",
            va="center", fontsize=7, color=C.AZUL, fontweight="bold")
    ax.text(XVAL + 0.08, i, f"({C.pct(f['ic_inf_pct'])} to "
            f"{C.pct(f['ic_sup_pct'])})", transform=tf, ha="left",
            va="center", fontsize=6.5, color=C.GRIS_OSCURO)

# ---------------------------------------------------------------- leyenda
def mk(col, m, ms, lw, label, fuerte=False):
    return Line2D([], [], color=col if fuerte else C.claro(col, 0.45), lw=lw, marker=m,
                  ms=ms, mfc=col, mec="white", mew=0.4, label=label)


mano = [
    mk(C.AZUL, "o", 5.0, 1.6, "IPWRA, district", fuerte=True),
    mk(C.BERMELLON, "^", 3.2, 0.7, "IPWRA, department"),
    mk(C.VERDE, "s", 3.2, 0.7, "District fixed effects"),
    mk(C.NARANJA, "D", 3.2, 0.7, "District fixed effects, weighted"),
]
fig.legend(handles=mano, loc="upper left", bbox_to_anchor=(0.0, 1.0),
           ncol=4, fontsize=7, columnspacing=1.5, handlelength=1.6,
           borderaxespad=0.3)

if __name__ == "__main__":
    C.guardar(fig, "fig_maduracion")
