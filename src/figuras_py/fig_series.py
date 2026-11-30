"""Figura fig_series: rendimiento y adopción de genética por ronda de la ENA.

Lee: results/tables/03_rendimiento.csv (media y EE del rendimiento por ronda),
     results/tables/03_adopcion_leche.csv (proporción y EE de adopción por
     técnica y ronda), results/tables/01_rondas.csv (productores de leche).
Escribe: results/figures/fig_series.{pdf,eps,png,tiff}.

(a) Rendimiento medio (L por vaca y año) con IC 95 %, línea dentro de cada
periodo comparable; 2019 hueco y gris; 2020 sin encuesta; 2014 sin rendimiento.
(b) Adopción de IA, reproductores mejorados y alguna técnica genética.
(c) Productores de leche por ronda, en forma de tabla.
"""
import matplotlib.pyplot as plt
import numpy as np

import comun as C

rend = C.tabla("03_rendimiento.csv")
adop = C.tabla("03_adopcion_leche.csv")
rondas = C.tabla("01_rondas.csv")

fig = plt.figure(figsize=(C.ANCHO, 67 * C.MM))
Y0, Y1 = 0.11, 0.765
axa = fig.add_axes([0.075, Y0, 0.375, Y1 - Y0])
axb = fig.add_axes([0.535, Y0, 0.29, Y1 - Y0])
axc = fig.add_axes([0.865, Y0, 0.135, Y1 - Y0])

X0, X1 = 2013.5, 2025.5
ANIOS = [2015, 2017, 2019, 2021, 2023, 2025]


def eje_anios(ax, x1=X1):
    ax.set_xlim(X0, x1)
    ax.set_xticks(ANIOS)
    ax.set_xticks(range(2014, 2026), minor=True)
    ax.tick_params(axis="x", which="minor", length=1.5, width=0.5)


def hueco(ax, anio, texto, y):
    """Banda gris tenue para una ronda sin dato, con nota vertical."""
    ax.axvspan(anio - 0.42, anio + 0.42, color="#F2F2F2", lw=0, zorder=0)
    ax.text(anio, y, texto, rotation=90, ha="center", va="bottom",
            fontsize=6.5, color=C.GRIS)


# ---------------------------------------------------------------- (a)
r = rend.set_index("anio")
r["lo"] = r["media"] - 1.96 * r["ee.rend_rec"]
r["hi"] = r["media"] + 1.96 * r["ee.rend_rec"]
YMIN, YMAX = 650, 1100
axa.set_ylim(YMIN, YMAX)
eje_anios(axa)
C.guias(axa)
hueco(axa, 2020, "no survey", YMIN + 12)
hueco(axa, 2014, "no yield data", YMIN + 12)

for periodo in ([2015, 2016, 2017, 2018], [2021, 2022, 2023, 2024, 2025]):
    d = r.loc[periodo]
    axa.plot(d.index, d["media"], color=C.AZUL, lw=0.9, zorder=2)
    axa.vlines(d.index, d["lo"], d["hi"], color=C.AZUL, lw=0.8, zorder=2)
    axa.plot(d.index, d["media"], "o", ms=3.6, color=C.AZUL, mec="white",
             mew=0.5, zorder=3)
d19 = r.loc[2019]
axa.vlines(2019, d19["lo"], d19["hi"], color=C.GRIS, lw=0.8, zorder=2)
axa.plot(2019, d19["media"], "o", ms=3.6, mfc="white", mec=C.GRIS, mew=0.9,
         zorder=3)
axa.text(2019, d19["hi"] + 14, "not\ncomparable", ha="center", va="bottom",
         fontsize=6.5, color=C.GRIS, linespacing=0.95)

# valores junto a cada punto (debajo si el intervalo de arriba choca)
for anio, fila in r.iterrows():
    col = C.GRIS if anio == 2019 else C.AZUL
    if anio == 2019:
        axa.text(anio + 0.22, fila["media"], f"{fila['media']:.0f}",
                 ha="left", va="center", fontsize=6.5, color=col)
        continue
    axa.text(anio, fila["lo"] - 8, f"{fila['media']:.0f}", ha="center",
             va="top", fontsize=6.5, color=col)
axa.set_ylabel("Milk yield (L per cow per year)")
axa.set_yticks([700, 800, 900, 1000, 1100])
C.titulo(axa, "Mean yield, 95% CI", y=1.03)

# ---------------------------------------------------------------- (b)
SERIES = [("gen_alguna", "Any genetic technique", C.VERDE, "s"),
          ("gen_repr", "Improved sires", C.NARANJA, "D"),
          ("gen_ia", "Artificial insemination", C.AZUL, "o")]
eje_anios(axb, x1=2025.5)
axb.set_ylim(0, 50)
axb.set_yticks([0, 10, 20, 30, 40, 50])
C.guias(axb)
hueco(axb, 2020, "no survey", 1.2)
hueco(axb, 2021, "not asked", 1.2)
mano = []
for var, nombre, col, mk in SERIES:
    d = adop[adop["variable"] == var].set_index("anio").sort_index()
    if d.empty:
        continue
    p = 100 * d["prop"]
    e = 196 * d["ee"]
    for tramo in (d.index[d.index <= 2019], d.index[d.index >= 2022]):
        if len(tramo) == 0:
            continue
        axb.plot(tramo, p.loc[tramo], color=col, lw=0.9, zorder=2)
        axb.vlines(tramo, (p - e).loc[tramo], (p + e).loc[tramo], color=col,
                   lw=0.6, zorder=2)
    h, = axb.plot(d.index, p, mk, ms=3.0 if mk != "D" else 2.7, color=col,
                  mec="white", mew=0.4, zorder=3, label=nombre)
    mano.append(h)
    ult = d.index.max()
    axb.text(ult + 0.35, p.loc[ult], f"{p.loc[ult]:.1f}%", ha="left",
             va="center", fontsize=7, color=col, fontweight="bold",
             clip_on=False)
axb.set_ylabel("Milk producers adopting (%)")
C.titulo(axb, "Adoption by round, 95% CI", y=1.03)
axb.legend(handles=mano[::-1], loc="lower left", bbox_to_anchor=(-0.03, 1.09),
           ncol=2, fontsize=7, handlelength=1.0, labelspacing=0.2,
           columnspacing=1.0, borderaxespad=0.0)

# ---------------------------------------------------------------- (c)
axc.axis("off")
axc.set_xlim(0, 1)
filas = rondas.set_index("anio")["productores"].to_dict()
anios = list(range(2014, 2026))
n = len(anios)
paso = 0.92 / n
axc.text(0.02, 1.0, "Round", ha="left", va="bottom", fontsize=7,
         color=C.GRIS_OSCURO, fontweight="bold")
axc.text(0.98, 1.0, "Milk\nproducers", ha="right", va="bottom", fontsize=7,
         color=C.GRIS_OSCURO, fontweight="bold", linespacing=0.95)
axc.plot([0, 1], [0.985, 0.985], color=C.GRIS_OSCURO, lw=0.6,
         transform=axc.transAxes, clip_on=False)
total = 0
for i, a in enumerate(anios):
    y = 0.955 - i * paso
    if i % 2 == 0:
        axc.add_patch(plt.Rectangle((0, y - paso / 2), 1, paso,
                                    color="#F4F4F4", lw=0, zorder=0))
    axc.text(0.02, y, str(a), ha="left", va="center", fontsize=7)
    if a in filas:
        total += filas[a]
        axc.text(0.98, y, f"{filas[a]:,}", ha="right", va="center",
                 fontsize=7)
    else:
        axc.text(0.98, y, "no survey", ha="right", va="center", fontsize=6.5,
                 color=C.GRIS)
yt = 0.955 - n * paso
axc.plot([0, 1], [yt + paso / 2, yt + paso / 2], color=C.GRIS_OSCURO, lw=0.6)
axc.text(0.02, yt, "All rounds", ha="left", va="center", fontsize=7,
         fontweight="bold")
axc.text(0.98, yt, f"{total:,}", ha="right", va="center", fontsize=7,
         fontweight="bold")
axc.set_ylim(yt - paso / 2, 1.0)

C.etiqueta(fig, axa, "a", x=0.005, y=0.94)
C.etiqueta(fig, axb, "b", x=0.468, y=0.94)
C.etiqueta(fig, axc, "c", x=0.86, y=0.94)

if __name__ == "__main__":
    C.guardar(fig, "fig_series")
