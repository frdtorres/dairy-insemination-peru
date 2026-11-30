# Years of artificial insemination use and milk yield on Peruvian dairy farms

Code, derived estimates and figures for the study **"Years of artificial insemination use and milk yield on Peruvian dairy farms"**
(manuscript submitted to *Information Processing in Agriculture*).

**Authors:** Richar Andre Vilca-Solorzano ([ORCID 0009-0003-2385-5263](https://orcid.org/0009-0003-2385-5263)),
Universidad Nacional del Altiplano de Puno, and Fred Torres-Cruz
([ORCID 0000-0003-0834-6834](https://orcid.org/0000-0003-0834-6834)), Universidad Nacional Agraria La Molina.

![Processing and modelling workflow](results/figures/fig_workflow.png)

## What the study does

Peru promotes artificial insemination on smallholder dairy farms, but its association with milk yield
had not been measured with national data. Since 2022 the National Agricultural Survey (ENA) of the National
Institute of Statistics and Informatics (INEI) records how many years each farm has used each practice.
This repository:

1. **Harmonises eleven ENA rounds (2014–2025)**: changing file formats, identifiers, questionnaires
   and sampling designs (strata, primary sampling units and expansion factors of each round).
2. **Adds remote-sensing covariates** computed in Google Earth Engine: SRTM altitude, dry-season
   MODIS NDVI and ERA5-Land frost days.
3. **Estimates the milk-yield differential of insemination by years of use** with design-weighted
   fixed effects, augmented inverse-probability weighting, a generalised propensity score and
   causal forests (`grf`).
4. **Publishes a decision-support viewer** with 13 design-based dairy indicators by department and
   province: <https://black-display-445217-p3.projects.earthengine.app/view/leche-genetica-peru>.

Main result: within districts, adopters produced about 20–30% more milk per cow than comparable
non-adopters. Department-level controls inflate the differential to about 30–44% (territorial
confounding), and the differential does not grow with years of use once district controls are used;
recalled years of use are heaped on multiples of five.

![Study area](results/figures/fig_mapa_peru.png)

## Repository structure

```text
R/                 numbered R scripts, run in order by R/00_run_all.R
  01-06            milk-producer base, practices, descriptives, territorial indicators, viewer export
  07-08            remote-sensing covariates and analytic file
  09-14            differential, maturation, heterogeneity, decomposition, return, robustness
  15-24            figures and tables (R/estilo_figuras.R holds the common style)
  25-26            revision analyses: district fixed effects, heaping of years of use,
                   sensitivity to unobserved confounding (E-value, Oster's delta)
src/gee/           Python scripts for Google Earth Engine (altitude, NDVI, frost)
src/figuras_py/    Python (matplotlib) scripts for Figures 3-6; run src/figuras_py/todo.py
src/tikz/          TikZ sources of the workflow diagram and graphical abstract
gee/               Earth Engine viewer (app_visor.js) and field dictionary
webapp/            stand-alone Leaflet version of the viewer
data/              README and manifests; raw INEI files are not redistributed
results/tables/    every estimate as CSV and LaTeX table
results/figures/   figures (PDF and PNG)
results/RESULTADOS.md   all key numbers with standard errors and software versions
docs/              design notes: survey harmonisation, figure guide, journal requirements
```

## Reproducing the results

1. **Microdata.** Download the ENA modules listed in `data/raw/MANIFEST.tsv` (chapters 100, 400A,
   400B, 500AB, 700, 800, 900 and the spatial base, rounds 2014–2019 and 2021–2025) from the INEI
   portal <https://proyectos.inei.gob.pe/microdatos/> into `data/raw/ENA/<year>/`. The manifest gives
   the expected file names and SHA-256 checksums.
2. **Software.** R 4.6 with `data.table`, `haven`, `survey`, `fixest`, `grf`, `nnet`, `sf`, `dplyr`,
   `ggplot2`, `patchwork`, `ggrepel`, `ggspatial`, `rnaturalearth`, `ragg` and `scales`
   (`RhpcBLASctl` is optional). Python 3 with `matplotlib`, `numpy`, `pandas` and `Pillow` for
   Figures 3-6, and `earthengine-api` for the Earth Engine covariates (an Earth Engine project is
   needed; set `PYTHON_EE` to the Python interpreter that has it).
3. **Run** `Rscript R/00_run_all.R` from the repository root. Each script states in its header what
   it reads, what it writes and how long it takes. Seeds are fixed and `sessionInfo()` is saved.

The district-level climate covariates are included in `data/external/clima/`. Point-level altitude
at the survey sampling points is not published because it locates survey segments.

## Data source and citation

Microdata: Instituto Nacional de Estadística e Informática (INEI), *Encuesta Nacional Agropecuaria*,
rounds 2014–2019 and 2021–2025, <https://proyectos.inei.gob.pe/microdatos/>.

If you use this code, please cite the article once published; until then, cite this repository
(GitHub's **Cite this repository** button uses `CITATION.cff`).

## License

Code: MIT License (see `LICENSE`). Derived estimates and figures: CC BY 4.0.

---

**Resumen en español.** *Años de uso de la inseminación artificial y rendimiento lechero en fincas
del Perú.* Este repositorio contiene el código, las estimaciones y las figuras del estudio
sobre el diferencial de leche por vaca asociado a la inseminación artificial y a sus años de uso,
con microdatos de la Encuesta Nacional Agropecuaria (INEI, 2014–2025), covariables de teledetección
de Google Earth Engine y bosques causales. Los microdatos del INEI no se redistribuyen: se descargan
del portal oficial siguiendo `data/raw/MANIFEST.tsv`.
