"""Figura fig_descomposicion: qué explica la brecha entre el decil superior y
la mediana del log rendimiento.

Lee: results/tables/12_descomposicion.csv (contribución de cada componente en
     puntos log y en % de la brecha, con EE bootstrap; fila "gap" con el tamaño
     de la brecha; filas gen_ia y gen_repr con el desglose de la genética).
Escribe: results/figures/fig_descomposicion.{pdf,eps,png,tiff}.

(a) Barras horizontales ordenadas con IC 95 % y el % escrito; "unexplained"
en gris. (b) Barra apilada al 100 % con etiquetas. Nota al pie con el tamaño
de la brecha, n y réplicas bootstrap.
"""
import matplotlib.pyplot as plt
import numpy as np

import comun as C

d = C.tabla("12_descomposicion.csv").set_index("componente")
gap = d.loc["gap"]
sub = d.loc[["gen_ia", "gen_repr"]]
d = d.drop(index=["gap", "gen_ia", "gen_repr"])

COLORES = {
    "Genetics": C.AZUL,
    "Territory and round": C.BERMELLON,
    "Feeding": C.VERDE,
    "Management": C.ROSA,
    "Herd size": C.NARANJA,
    "Services": C.CELESTE,
    "Unexplained": "#A6A6A6",
}
expl = d.drop(index="Unexplained").sort_values("pct_brecha", ascending=False)
orden = list(expl.index) + ["Unexplained"]
d = d.loc[orden]

fig = plt.figure(figsize=(C.ANCHO, 60 * C.MM))
Y0, Y1 = 0.215, 0.86
axa = fig.add_axes([0.155, Y0, 0.43, Y1 - Y0])
axb = fig.add_axes([0.70, Y0, 0.045, Y1 - Y0])

# ---------------------------------------------------------------- (a)
ys = np.arange(len(orden))
for y, (comp, f) in zip(ys, d.iterrows()):
    col = COLORES[comp]
    axa.barh(y, f["pct_brecha"], height=0.62, color=col, lw=0, zorder=2)
    lo = max(f["pct_brecha"] - 1.96 * f["ee_pct"], 0)
    hi = f["pct_brecha"] + 1.96 * f["ee_pct"]
    axa.plot([lo, hi], [y, y], color=C.GRIS_OSCURO, lw=0.7, zorder=3)
    for xx in (lo, hi):
        axa.plot([xx, xx], [y - 0.14, y + 0.14], color=C.GRIS_OSCURO, lw=0.7,
                 zorder=3)
    axa.text(hi + 1.2, y, f"{C.pct(f['pct_brecha'])}%", ha="left",
             va="center", fontsize=7, fontweight="bold",
             color=C.GRIS_OSCURO if comp == "Unexplained" else col)
axa.set_yticks(ys)
axa.set_yticklabels([o.replace("Territory and round", "Territory and round")
                     for o in orden])
axa.tick_params(axis="y", length=0, pad=4)
axa.set_ylim(len(orden) - 0.45, -0.55)
axa.set_xlim(0, 85)
axa.set_xticks([0, 20, 40, 60, 80])
C.guias(axa, "x")
axa.set_xlabel("Share of the top decile – median gap (%), 95% CI")
# desglose de la genética
ig = orden.index("Genetics")
gi, gr_ = sub.loc["gen_ia", "pct_brecha"], sub.loc["gen_repr", "pct_brecha"]
hi_g = d.loc["Genetics", "pct_brecha"] + 1.96 * d.loc["Genetics", "ee_pct"]
axa.text(hi_g + 11, ig, f"(AI {C.pct(gi)}% + improved sires {C.pct(gr_)}%)",
         ha="left", va="center", fontsize=6.5, color=C.AZUL)
C.titulo(axa, "Contribution of each component", x=-0.3, y=1.03)

# ---------------------------------------------------------------- (b)
pila = ["Unexplained"] + list(expl.index)  # de abajo arriba
base = 0.0
centros = []
for comp in pila:
    v = d.loc[comp, "pct_brecha"]
    axb.bar(0, v, bottom=base, width=1.0, color=COLORES[comp],
            edgecolor="white", lw=0.4, zorder=2)
    centros.append(base + v / 2)
    base += v
axb.set_xlim(-0.5, 0.5)
axb.set_ylim(0, 100)
axb.set_xticks([])
axb.set_yticks([0, 25, 50, 75, 100])
axb.set_ylabel("Share of gap (%)")
axb.spines["bottom"].set_visible(False)
# etiquetas: de arriba abajo, separadas al menos MIN puntos
MIN = 7.2
pos = [0.0] * len(centros)
tope = 97.0
for k in range(len(centros) - 1, -1, -1):
    pos[k] = min(centros[k], tope)
    tope = pos[k] - MIN
for comp, c, p in zip(pila, centros, pos):
    v = d.loc[comp, "pct_brecha"]
    col = C.GRIS_OSCURO if comp == "Unexplained" else COLORES[comp]
    axb.plot([0.52, 0.75, 1.2], [c, c, p],
             color=C.GRIS, lw=0.4, clip_on=False, transform=axb.transData)
    axb.text(1.3, p, f"{comp}", ha="left", va="center", fontsize=7,
             clip_on=False)
    axb.text(6.0, p, f"{C.pct(v)}%", ha="right", va="center",
             fontsize=7, fontweight="bold", color=col, clip_on=False)
C.titulo(axb, "Stacked to 100%", x=-0.5, y=1.03)

# ---------------------------------------------------------------- nota
b, ee, n, B = gap["b"], gap["ee"], int(gap["n"]), int(gap["B"])
fig.text(0.005, 0.015,
         f"Gap between the top decile and the median of log yield: "
         f"{b:.3f} log points (SE {ee:.3f}), a {np.exp(b):.2f}-fold "
         f"difference; n = {n:,} farm-round records; bootstrap B = {B}.",
         fontsize=6.5, color=C.GRIS_OSCURO, ha="left", va="bottom")

C.etiqueta(fig, axa, "a", x=0.005, y=0.925)
C.etiqueta(fig, axb, "b", x=0.615, y=0.925)

if __name__ == "__main__":
    C.guardar(fig, "fig_descomposicion")
