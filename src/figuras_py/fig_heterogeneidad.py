"""Figura fig_heterogeneidad: efecto de la IA por grupo de productores.

Lee: results/tables/18_ml_grupos.csv (efecto del bosque causal de la IA por
     grupo, n de fincas y de adoptantes), results/tables/18_ml_ate.csv (efecto
     promedio del bosque, línea punteada), results/tables/11_heterogeneidad.csv
     (efectos fijos ponderados por grupo: altitud, forraje y Puno).
Escribe: results/figures/fig_heterogeneidad.{pdf,eps,png,tiff}.

Puntos con IC 95 % del bosque causal por grupo, con encabezados de grupo en
color; marcador hueco para los efectos fijos ponderados donde existen;
columnas de n de fincas y de adoptantes de IA alineadas a la derecha.
"""
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D

import comun as C

gr = C.tabla("18_ml_grupos.csv")
gr = gr[gr["tecnica"] == "AI"].set_index(["dimension", "grupo"])
ate = C.tabla("18_ml_ate.csv")
ate = ate[(ate["modelo"] == "Causal forest, AI") & (ate["objetivo"] == "ATE")]
ate = float(ate["efecto_pct"].iloc[0])
het = C.tabla("11_heterogeneidad.csv")
het = het[(het["tecnica"] == "AI") & (het["ponderado"].astype(str).str.upper()
                                      == "TRUE")]
het = het.set_index(["grupo_var", "grupo"])

GRUPOS = [  # (dimensión en CSV, encabezado, color, grupos en orden)
    ("Altitude", "Altitude", C.AZUL, ["<2300 m", "2300-3500 m", ">3500 m"]),
    ("Herd size", "Herd size (cattle)", C.NARANJA,
     ["1-3 head", "4-10 head", ">10 head"]),
    ("Stored forage", "Stored forage", C.VERDE,
     ["No stored forage", "Stores forage"]),
    ("Natural region", "Natural region", C.BERMELLON,
     ["Coast", "Highlands", "Amazon"]),
    ("Puno", "Puno vs rest of Peru", C.ROSA, ["Puno", "Rest of Peru"]),
]


def texto_grupo(g):
    return (g.replace("-", "–").replace("<", "< ").replace(">", "> ")
            .replace("No stored forage", "Does not store forage"))


filas = []  # (y, tipo, datos)
y = 0.0
for dim, enc, col, gs in GRUPOS:
    filas.append((y, "enc", (enc, col)))
    y += 0.85
    for g in gs:
        filas.append((y, "fila", (dim, g, col)))
        y += 1.0
    y += 0.25
YMAX = y - 0.25

fig = plt.figure(figsize=(C.ANCHO, 92 * C.MM))
Y0, Y1 = 0.088, 0.915
ax = fig.add_axes([0.185, Y0, 0.62, Y1 - Y0])
XMIN, XMAX = -5, 118
ax.set_xlim(XMIN, XMAX)
ax.set_ylim(YMAX - 0.35, -0.55)
ax.set_yticks([])
ax.spines["left"].set_visible(False)
ax.set_xticks([0, 20, 40, 60, 80, 100])
C.guias(ax, "x")
ax.axvline(0, color=C.GRIS_OSCURO, lw=0.6, zorder=1)
ax.axvline(ate, color=C.GRIS_OSCURO, lw=0.7, ls=(0, (1.5, 1.5)), zorder=1)
ax.text(ate + 1.2, -0.55, f"Average effect {C.pct(ate)}%", ha="left",
        va="bottom", fontsize=7, color=C.GRIS_OSCURO)
ax.set_xlabel("Yield gain of AI adopters over non-adopters (%), "
              "causal forest, 95% CI")

tf = ax.get_yaxis_transform()
XLAB, XN, XA = -0.298, 1.13, 1.285
ax.text(XN, -0.55, "Farms", transform=tf, ha="right", va="bottom",
        fontsize=7, fontweight="bold", color=C.GRIS_OSCURO)
ax.text(XA, -0.55, "AI\nadopters", transform=tf, ha="right", va="bottom",
        fontsize=7, fontweight="bold", color=C.GRIS_OSCURO, linespacing=0.95)

k = 0
for yy, tipo, d in filas:
    if tipo == "enc":
        enc, col = d
        ax.text(XLAB, yy, enc, transform=tf, ha="left", va="center",
                fontsize=7.5, fontweight="bold", color=col)
        ax.plot([XLAB, XA], [yy + 0.42, yy + 0.42], transform=tf,
                color=C.claro(col, 0.5), lw=0.5, clip_on=False)
        continue
    dim, g, col = d
    if k % 2 == 0:
        ax.axhspan(yy - 0.5, yy + 0.5, color="#F6F6F6", lw=0, zorder=0)
    k += 1
    f = gr.loc[(dim, g)]
    hay_fe = (dim, g) in het.index
    yb = yy - 0.12 if hay_fe else yy
    ax.plot([f["ic_inf_pct"], f["ic_sup_pct"]], [yb, yb], color=col, lw=1.3,
            zorder=3, solid_capstyle="butt")
    ax.plot(f["efecto_pct"], yb, "o", ms=5.0, color=col, mec="white",
            mew=0.6, zorder=4)
    ax.text(f["ic_sup_pct"] + 1.5, yb, C.pct(f["efecto_pct"]), ha="left",
            va="center", fontsize=6.5, color=col, fontweight="bold", zorder=5)
    if hay_fe:
        h = het.loc[(dim, g)]
        yf = yy + 0.25
        ax.plot([h["ic_inf_pct"], h["ic_sup_pct"]], [yf, yf],
                color=C.GRIS, lw=0.6, zorder=2, solid_capstyle="butt")
        ax.plot(h["efecto_pct"], yf, "D", ms=3.2, mfc="white", mec=C.GRIS_OSCURO,
                mew=0.7, zorder=3)
    ax.text(XLAB + 0.025, yy, texto_grupo(g), transform=tf, ha="left",
            va="center", fontsize=7)
    ax.text(XN, yy, f"{int(f['n']):,}", transform=tf, ha="right", va="center",
            fontsize=7)
    ax.text(XA, yy, f"{int(f['adoptantes_ia']):,}", transform=tf, ha="right",
            va="center", fontsize=7)

mano = [
    Line2D([], [], color=C.GRIS_OSCURO, lw=1.3, marker="o", ms=5,
           mec="white", mew=0.6, label="Causal forest (colour by group)"),
    Line2D([], [], color=C.GRIS, lw=0.6, marker="D", ms=3.2, mfc="white",
           mec=C.GRIS_OSCURO, mew=0.7, label="Fixed effects, weighted"),
    Line2D([], [], color=C.GRIS_OSCURO, lw=0.7, ls=(0, (1.5, 1.5)),
           label="Average effect, causal forest"),
]
fig.legend(handles=mano, loc="upper left", bbox_to_anchor=(0.0, 1.0), ncol=3,
           fontsize=7, columnspacing=1.6, borderaxespad=0.3)

if __name__ == "__main__":
    C.guardar(fig, "fig_heterogeneidad")
