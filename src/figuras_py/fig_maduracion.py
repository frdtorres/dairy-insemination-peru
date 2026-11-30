"""Figura fig_maduracion: la ganancia de la IA crece con los años de uso.

Lee: results/tables/10_tramos.csv (efectos fijos sin ponderar y ponderados,
     n de adoptantes por tramo), results/tables/10_gps_tramos.csv (puntaje de
     propensión generalizado), results/tables/18_ml_tramos.csv (bosque causal),
     results/tables/10_dosis_respuesta.csv (curva dosis-respuesta continua).
Escribe: results/figures/fig_maduracion.{pdf,eps,png,tiff}.

(a) Ganancia de rendimiento (%) de los adoptantes de IA frente a no adoptantes
por tramo de años de uso: estimador principal (efectos fijos) grande en azul
con su IC 95 %, los otros tres estimadores como marcadores pequeños.
(b) Ganancia relativa a un año de uso (dosis-respuesta), con banda de IC 95 %.
"""
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from matplotlib.patches import Patch

import comun as C

tr = C.tabla("10_tramos.csv")
tr = tr[tr["tec"] == "AI"]
gps = C.tabla("10_gps_tramos.csv").set_index("tramo")
bos = C.tabla("18_ml_tramos.csv").set_index("tramo")
dos = C.tabla("10_dosis_respuesta.csv")

TRAMOS = ["0-2", "3-5", "6-10", "11+"]
fe = tr[tr["modelo"] == "AI, FE"].set_index("tramo").loc[TRAMOS]
few = tr[tr["modelo"] == "AI, FE weighted"].set_index("tramo").loc[TRAMOS]

fig = plt.figure(figsize=(C.ANCHO, 62 * C.MM))
Y0, Y1 = 0.135, 0.735
axa = fig.add_axes([0.155, Y0, 0.29, Y1 - Y0])
axb = fig.add_axes([0.655, Y0, 0.335, 0.785 - Y0])

# ---------------------------------------------------------------- (a)
OTROS = [  # (tabla, nombre, color, marcador, desplazamiento vertical)
    (few, "Fixed effects, weighted", C.NARANJA, "D", 0.0),
    (gps.loc[TRAMOS], "Generalised propensity score", C.VERDE, "s", 0.15),
    (bos.loc[TRAMOS], "Causal forest", C.BERMELLON, "^", 0.30),
]
D_PRINC = -0.19
XMIN, XMAX = -10, 75
axa.set_xlim(XMIN, XMAX)
axa.set_ylim(-0.5, len(TRAMOS) - 0.45)
axa.invert_yaxis()
axa.set_yticks([])
axa.spines["left"].set_visible(False)
axa.set_xticks([0, 20, 40, 60])
C.guias(axa, "x")
axa.axvline(0, color=C.GRIS_OSCURO, lw=0.6, zorder=1)
for i in range(len(TRAMOS)):
    if i % 2 == 0:
        axa.axhspan(i - 0.45, i + 0.5, color="#F6F6F6", lw=0, zorder=0)

for tab, nombre, col, mk, dy in OTROS:
    for i, t in enumerate(TRAMOS):
        f = tab.loc[t]
        y = i + dy
        axa.plot([f["ic_inf_pct"], f["ic_sup_pct"]], [y, y], color=C.claro(col, 0.45),
                 lw=0.7, zorder=2, solid_capstyle="butt")
        axa.plot(f["efecto_pct"], y, mk, ms=3.0, color=col, mec="white",
                 mew=0.3, zorder=3)
for i, t in enumerate(TRAMOS):
    f = fe.loc[t]
    y = i + D_PRINC
    axa.plot([f["ic_inf_pct"], f["ic_sup_pct"]], [y, y], color=C.AZUL, lw=1.6,
             zorder=4, solid_capstyle="butt")
    axa.plot(f["efecto_pct"], y, "o", ms=5.6, color=C.AZUL, mec="white",
             mew=0.6, zorder=5)
axa.set_xlabel("Yield gain over non-adopters (%)")

# columnas tipo tabla: tramo y n a la izquierda; valor principal a la derecha
tf = axa.get_yaxis_transform()  # x en ejes, y en datos
XLAB, XN, XVAL = -0.43, -0.04, 1.03
encab = -0.52
axa.text(XLAB, encab, "Years of\nAI use", transform=tf, ha="left", va="bottom",
         fontsize=7, fontweight="bold", color=C.GRIS_OSCURO, linespacing=0.95)
axa.text(XN, encab, "AI\nadopters", transform=tf, ha="right", va="bottom",
         fontsize=7, fontweight="bold", color=C.GRIS_OSCURO, linespacing=0.95)
axa.text(XVAL, encab, "Fixed effects,\n% (95% CI)", transform=tf, ha="left",
         va="bottom", fontsize=7, fontweight="bold", color=C.AZUL,
         linespacing=0.95)
for i, t in enumerate(TRAMOS):
    f = fe.loc[t]
    axa.text(XLAB, i, t.replace("-", "–"), transform=tf, ha="left",
             va="center", fontsize=7)
    axa.text(XN, i, f"{int(f['n_tramo']):,}", transform=tf, ha="right",
             va="center", fontsize=7)
    axa.text(XVAL, i, f"{C.pct(f['efecto_pct'])}", transform=tf, ha="left",
             va="center", fontsize=7, color=C.AZUL, fontweight="bold")
    axa.text(XVAL + 0.115, i, f"({C.pct(f['ic_inf_pct'])} to "
             f"{C.pct(f['ic_sup_pct'])})", transform=tf, ha="left",
             va="center", fontsize=6.5, color=C.GRIS_OSCURO)

# ---------------------------------------------------------------- (b)
dos = dos.sort_values("anios")
x = dos["anios"]
axb.fill_between(x, dos["ic_inf_pct"], dos["ic_sup_pct"],
                 color=C.claro(C.AZUL, 0.85), lw=0, zorder=1)
axb.plot(x, dos["ic_inf_pct"], color=C.claro(C.AZUL, 0.55), lw=0.4, zorder=2)
axb.plot(x, dos["ic_sup_pct"], color=C.claro(C.AZUL, 0.55), lw=0.4, zorder=2)
axb.axhline(0, color=C.GRIS_OSCURO, lw=0.6, zorder=2)
axb.plot(x, dos["dif_pct"], color=C.AZUL, lw=1.3, zorder=3)
axb.plot(x, dos["dif_pct"], "o", ms=3.0, color=C.AZUL, mec="white", mew=0.4,
         zorder=4)
for a in (5, 10, 15, 25):
    v = dos.set_index("anios").loc[a, "dif_pct"]
    axb.text(a, v + 4.5, C.pct(v), ha="center", va="bottom", fontsize=7,
             color=C.AZUL, fontweight="bold")
YMIN = -30
axb.set_ylim(YMIN, 85)
axb.set_xlim(0, 26.5)
axb.set_xticks([1, 5, 10, 15, 20, 25])
axb.set_yticks([-20, 0, 20, 40, 60, 80])
C.guias(axb)
# marcas de los años evaluados, abajo
axb.plot(x, [YMIN + 2.5] * len(x), "|", ms=4, mew=0.7, color=C.GRIS_OSCURO,
         zorder=3)
axb.text(26.3, YMIN + 5.5, "years evaluated", ha="right", va="bottom",
         fontsize=6.5, color=C.GRIS)
axb.set_xlabel("Years of AI use")
axb.set_ylabel("Yield gain relative to 1 year (%)")
n = int(dos["n"].iloc[0])
axb.text(0.6, 82, f"AI adopters, n = {n:,}", ha="left", va="top", fontsize=6.5,
         color=C.GRIS)

C.titulo(axa, "Gain over non-adopters, by years of AI use", x=-0.43, y=1.13)
yt = axa.get_position().y0 + 1.13 * axa.get_position().height
fig.text(axb.get_position().x0 - 0.055, yt, "Dose response, relative to 1 year of use", fontsize=7.5, color=C.GRIS_OSCURO,
         fontweight="bold", ha="left", va="bottom")

# ---------------------------------------------------------------- leyenda
mano = [
    Line2D([], [], color=C.AZUL, lw=1.6, marker="o", ms=5.2, mec="white",
           mew=0.5, label="Fixed effects (main)"),
    Line2D([], [], color=C.claro(C.NARANJA, 0.45), lw=0.7, marker="D", ms=3,
           mfc=C.NARANJA, mec="white", mew=0.3, label="Fixed effects, weighted"),
    Line2D([], [], color=C.claro(C.VERDE, 0.45), lw=0.7, marker="s", ms=3,
           mfc=C.VERDE, mec="white", mew=0.3,
           label="Generalised propensity score"),
    Line2D([], [], color=C.claro(C.BERMELLON, 0.45), lw=0.7, marker="^", ms=3,
           mfc=C.BERMELLON, mec="white", mew=0.3, label="Causal forest"),
    Patch(facecolor=C.claro(C.AZUL, 0.85), edgecolor="none",
          label="95% confidence interval (b)"),
]
fig.legend(handles=mano, loc="upper left", bbox_to_anchor=(0.0, 1.0),
           ncol=5, fontsize=7, columnspacing=1.3, handlelength=1.6,
           borderaxespad=0.3)

C.etiqueta(fig, axa, "a", x=0.005, y=0.835)
C.etiqueta(fig, axb, "b", x=0.555, y=0.835)

if __name__ == "__main__":
    C.guardar(fig, "fig_maduracion")
