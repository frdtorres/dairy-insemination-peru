"""Figura suplementaria fig_dosis: curva dosis-respuesta de los años de uso de la IA.

Lee: results/tables/10_dosis_respuesta.csv (puntaje de propensión generalizado
     continuo entre adoptantes de IA, R/10_maduracion.R).
Escribe: results/figures/fig_dosis.{pdf,eps,png,tiff}.

Rendimiento relativo a un año de uso, con banda de IC 95 % (bootstrap por UPM).
Antes era el panel (b) de fig_maduracion; pasó al suplementario porque el
modelo de tratamiento y el de resultado solo controlan región natural, banda
de altitud y ronda (R/10_maduracion.R, función drf), no el departamento ni
el distrito.
"""
import matplotlib.pyplot as plt

import comun as C

dos = C.tabla("10_dosis_respuesta.csv").sort_values("anios")

fig = plt.figure(figsize=(90 * C.MM, 62 * C.MM))
ax = fig.add_axes([0.16, 0.17, 0.80, 0.78])
x = dos["anios"]
ax.fill_between(x, dos["ic_inf_pct"], dos["ic_sup_pct"],
                color=C.claro(C.AZUL, 0.85), lw=0, zorder=1)
ax.plot(x, dos["ic_inf_pct"], color=C.claro(C.AZUL, 0.55), lw=0.4, zorder=2)
ax.plot(x, dos["ic_sup_pct"], color=C.claro(C.AZUL, 0.55), lw=0.4, zorder=2)
ax.axhline(0, color=C.GRIS_OSCURO, lw=0.6, zorder=2)
ax.plot(x, dos["dif_pct"], color=C.AZUL, lw=1.3, zorder=3)
ax.plot(x, dos["dif_pct"], "o", ms=3.0, color=C.AZUL, mec="white", mew=0.4,
        zorder=4)
for a in (5, 10, 15, 25):
    v = dos.set_index("anios").loc[a, "dif_pct"]
    ax.text(a, v + 4.5, C.pct(v), ha="center", va="bottom", fontsize=7,
            color=C.AZUL, fontweight="bold")
YMIN = -30
ax.set_ylim(YMIN, 85)
ax.set_xlim(0, 26.5)
ax.set_xticks([1, 5, 10, 15, 20, 25])
ax.set_yticks([-20, 0, 20, 40, 60, 80])
C.guias(ax)
ax.plot(x, [YMIN + 2.5] * len(x), "|", ms=4, mew=0.7, color=C.GRIS_OSCURO,
        zorder=3)
ax.text(26.3, YMIN + 5.5, "years evaluated", ha="right", va="bottom",
        fontsize=6.5, color=C.GRIS)
ax.set_xlabel("Years of AI use")
ax.set_ylabel("Yield relative to 1 year of use (%)")
n = int(dos["n"].iloc[0])
ax.text(0.6, 82, f"AI adopters, n = {n:,}", ha="left", va="top", fontsize=6.5,
        color=C.GRIS)

if __name__ == "__main__":
    C.guardar(fig, "fig_dosis")
