# Revisión de literatura para la versión revisada (29/11/2026)

Complemento de `LITERATURA_PAPER1.md` y de `manuscript/references.bib`. No se tocó el manuscrito. Las entradas nuevas están en `docs/referencias_nuevas.bib` (39 entradas, ninguna clave repetida con `references.bib`).

## Cómo se verificó

- Cada DOI se consultó en la API de Crossref (o de DataCite para los conjuntos de datos) y se resolvió en doi.org; el BibTeX se bajó por negociación de contenido desde doi.org, no se escribió de memoria.
- Las fuentes sin DOI (INEI, Natural Earth) llevan una URL que respondió HTTP 200 el 29/11/2026.
- Ya estaban en `references.bib` y **no se repiten**: Crump et al. 2009 (`crump2009`), Solon, Haider y Wooldridge 2015 (`solon2015`), Abadie et al. 2023 (`abadie2023`), Farr et al. 2007 (`farr2007`, artículo SRTM), Didan 2021 (`didan2021`, MOD13Q1 [dataset] con DOI 10.5067/MODIS/MOD13Q1.061), Muñoz-Sabater et al. 2021 (`munozsabater2021`), Gorelick et al. 2017 (`gorelick2017`).
- Fuentes de datos se identificaron en el código: `R/estilo_figuras.R` (rnaturalearth, `ig_distrito.geojson`), `src/gee/*.py` (USGS/SRTMGL1_003, MODIS/061/MOD13Q1, ECMWF/ERA5_LAND/DAILY_AGGR), `data/external/MANIFEST.tsv` (límites INEI), `src/tikz/fig_workflow.tex` ("Census 2017 frame").

## 1. Citas de datos (formato [dataset] de Elsevier) — 7 entradas

| Clave | Fuente | Identificador | Dónde va en el manuscrito |
|---|---|---|---|
| `inei_ena_series` | INEI, ENA, rondas 2014–2019 y 2021–2025, microdatos | URL https://proyectos.inei.gob.pe/microdatos/ (sin DOI) | **Sustituye a `inei_ena`**: Methods 2.1 "We used the microdata of the National Agricultural Survey (ENA)…" y Data availability. Lista las rondas y los módulos usados. |
| `inei_limites` | INEI, límites distritales y departamentales (`ig_distrito`, `ig_departamento`) | URL https://ide.inei.gob.pe/ (sin DOI) | Pie de la Fig. 1 (mapa de estudio) y Sección 2.8 (visor): "…district boundaries of the INEI \cite{inei_limites}". Confirmar en el geoportal la fecha de la versión de los límites. |
| `inei_censo2017` | INEI, Censos Nacionales 2017 | URL https://censos2017.inei.gob.pe/redatam/ (sin DOI) | **Solo si se mantiene** "Census 2017 frame" en la Fig. 2 (flujo). Si los códigos distritales vienen solo del ubigeo de la ENA, quitarla del diagrama y no citarla. |
| `nasajpl2013srtm` | NASA JPL, SRTMGL1 v003 | 10.5067/MEaSUREs/SRTM/SRTMGL1.003 (DataCite, resuelve) | Methods 2.3: "We extracted the elevation of the SRTM 1 arc-second digital elevation model \cite{farr2007,nasajpl2013srtm}". El artículo (farr2007) describe la misión; esta es la cita del producto. |
| `didan2021` (ya existe) | MOD13Q1 v061 | 10.5067/MODIS/MOD13Q1.061 | Ya citado; no requiere cambio. |
| `c3s2019era5land` | C3S, ERA5-Land hourly | 10.24381/cds.e2161bac (DataCite, resuelve) | Methods 2.3: "…frost days … from ERA5-Land \cite{munozsabater2021,c3s2019era5land}". Earth Engine sirve `ECMWF/ERA5_LAND/DAILY_AGGR`, derivado del horario; existe también el producto diario de CDS (10.24381/cds.e9c9c792, verificado), pero no es el que lee GEE, así que se cita el horario. |
| `naturalearth` | Natural Earth, Admin 0 (1:50m) y lagos (1:10m) | URL https://www.naturalearthdata.com/ (sin DOI) | Pie de la Fig. 1: países vecinos y lagos. Añadir la versión de Natural Earth que devuelve `ne_download()`. |
| `massicotte2017rnaturalearth` | Paquete R rnaturalearth 1.2.0 | 10.32614/CRAN.package.rnaturalearth | Sección 2.9 (software), junto a fixest/survey/grf. Opcional. |

## 2. Faltantes metodológicos — 15 entradas

| Clave | Referencia | DOI | Frase o sección |
|---|---|---|---|
| `montgomery2018` | Montgomery, Nyhan y Torres (2018) AJPS 62:760–775 | 10.1111/ajps.12357 | Methods 2.4 (covariables) o Limitations: las prácticas de alimentación y manejo (ensilado, concentrado, registros, buenas prácticas de ordeño, asistencia técnica) pueden ser consecuencia de la IA. Frase propuesta: "Feeding and management practices may themselves respond to AI adoption; conditioning on them can bias the differential \cite{montgomery2018,rosenbaum1984}, so we report models with and without these covariates." |
| `rosenbaum1984` | Rosenbaum (1984) JRSS A 147:656–666 | 10.2307/2981697 | Misma frase; fuente clásica del sesgo por ajustar por una variable afectada por el tratamiento. |
| `angrist2009` | Angrist y Pischke (2009) *Mostly Harmless Econometrics* | 10.1515/9781400829828 | Misma frase ("bad controls", sección 3.2.3). Usar esta o Montgomery, no hace falta todo. |
| `acharya2016` | Acharya, Blackwell y Sen (2016) APSR 110:512–529 | 10.1017/S0003055416000216 | Discussion 4.3 (genética, alimento y altura): si se quiere separar el efecto directo de la IA del que pasa por el alimento, el efecto directo controlado (g-estimación secuencial). Solo si se hace ese análisis. |
| `heitjan1990` | Heitjan y Rubin (1990) JASA 85:304–314 | 10.1080/01621459.1990.10476202 | Limitations: "recalled years of use are heaped on round numbers (5, 10, 15 and 20 years) \cite{huttenlocher1990,heitjan1990}". Respalda que los intervalos amplios (6–10, ≥11) reducen el sesgo del amontonamiento. |
| `huttenlocher1990` | Huttenlocher, Hedges y Bradburn (1990) JEP:LMC 16:196–213 | 10.1037/0278-7393.16.2.196 | Misma frase: el redondeo de tiempos transcurridos crece con la duración, como en los años de uso. |
| `torelli1993` | Torelli y Trivellato (1993) J. Econometrics 59:187–211 | 10.1016/0304-4076(93)90045-7 | Alternativa econométrica a Heitjan y Rubin: amontonamiento en duraciones declaradas en encuestas. Opcional. |
| `ahearn2009` | A'Hearn, Baten y Crayen (2009) J. Econ. Hist. 69:783–808 | 10.1017/S0022050709001120 | Opcional, si se calcula un índice de amontonamiento (Whipple) para los años de uso en el apéndice. |
| `cameron2015` | Cameron y Miller (2015) JHR 50:317–372 | 10.3368/jhr.50.2.317 | Methods 2.5: "standard errors clustered by PSU within round \cite{abadie2023,cameron2015}". Útil para justificar el número de conglomerados y el bootstrap por PSU. |
| `mundlak1978` | Mundlak (1978) Econometrica 46:69–85 | 10.2307/1913646 | Methods 2.6 (bosque causal): grf no admite efectos fijos; si se añaden medias distritales de las covariables (dispositivo de Mundlak) o se centran $Y$ y $W$ por distrito antes de la ortogonalización, citar aquí. Frase: "To mimic district fixed effects in the forest we added district means of the covariates \cite{mundlak1978}". |
| `clarke2025` | Clarke y Polselli (2025) Econometrics J. 29:69–86 | 10.1093/ectj/utaf011 | Misma sección o Limitations: DML con efectos fijos (transformaciones within/primeras diferencias y Mundlak). Justifica que la ortogonalización con efectos fijos está resuelta en la literatura y explica por qué la versión con FE del modelo lineal y el bosque no son directamente comparables. |
| `semenova2023` | Semenova et al. (2023) Quant. Econ. 14:471–510 | 10.3982/QE1670 | Opcional; efectos heterogéneos con ML en paneles. La ENA no es panel, así que solo si un revisor pide la conexión. |
| `li2018` | Li, Morgan y Zaslavsky (2018) JASA 113:390–400 | 10.1080/01621459.2016.1260466 | Methods 2.5, como análisis de sensibilidad del recorte: pesos de superposición (overlap weights) en lugar de truncar en [0,01; 0,99]. |
| `ma2020` | Ma y Wang (2020) JASA 115:1851–1860 | 10.1080/01621459.2019.1660173 | Misma frase. **Atención:** el manuscrito cita `crump2009` para truncar en [0,01; 0,99], pero la regla de Crump et al. es descartar fuera de [0,1; 0,9] (o la cota óptima). Un revisor lo notará. Proponer: "trimmed to [0.01, 0.99] \cite{ma2020}; the Crump et al. rule [0.1, 0.9] \cite{crump2009} and overlap weights \cite{li2018} gave …". |
| `oster2019` | Oster (2019) JBES 37:187–204 | 10.1080/07350015.2016.1227711 | Limitations ("conditional differentials under no unobserved confounding"): cotas de sensibilidad a no observables. Está en `LITERATURA_PAPER1.md` pero no en `references.bib`. |

Ya presentes y bien usados: `solon2015` y `abadie2023` (Methods 2.5). Recomendación: en esa frase decir **por qué** se pondera (heterogeneidad del efecto según el diseño, Solon et al.) y no solo que se hizo.

## 3. Literatura de dominio — 15 entradas

### 3a. Mejoramiento genético e IA en Perú y los Andes

| Clave | Referencia | DOI | Frase o sección |
|---|---|---|---|
| `alvarezgarcia2025` | Alvarez-García et al. (2025) Vet. Anim. Sci. 27:100427 | 10.1016/j.vas.2025.100427 | Introducción, párrafo 1: "Peru follows this path in its highland dairy basins \cite{alvarezgarcia2025}". Es la revisión más directa del mejoramiento bovino en la sierra peruana. |
| `figueroa2025` | Figueroa et al. (2025) Animal Biotechnology 36 | 10.1080/10495398.2025.2547344 | Misma frase o Discussion 4.4 (decisiones): programas de mejora y genómica en el Perú. |
| `vasquezperez2022` | Vásquez Pérez et al. (2022) Agric. Soc. Desarrollo 19(3) | 10.22231/asyd.v19i3.1358 | Introducción, párrafo 2 ("almost all empirical studies record adoption as a binary state…"): estudio peruano de determinantes de adopción de tecnologías de mejora genética, con adopción binaria. Refuerza el hueco. |
| `vasquez2026` | Vásquez et al. (2026) Front. Vet. Sci. 13 | 10.3389/fvets.2026.1936252 | Introducción, párrafo 3, junto a estudios andinos: caracterización de sistemas lecheros en los Andes amazónicos del Perú. |
| `faure2017` | Faure et al. (2017) J. Agric. Educ. Ext. 23:197–211 | 10.1080/1389224X.2017.1320639 | Discussion 4.3 o 4.4: la asistencia técnica (covariable) y los servicios de IA en el valle del Mantaro pasaron a privados; explica por qué la asistencia técnica y la IA van juntas. |
| `gamarra2014` | Gamarra y Cabrera (2014) Anales Científicos 75:191 | 10.21704/ac.v75i1.950 | Limitations ("the cost of insemination … is not recorded"): único análisis técnico-económico peruano de un protocolo de IA encontrado (Holstein, costa). Revista de alcance local. |
| `castromunoz2020` | Castro Muñoz et al. (2020) JARTS 121:233–241 | 10.17170/kobra-202010191971 | Introducción, párrafo 3, o Discussion 4.3: manejo y estructura de la finca frente al rendimiento en lechería andina de Ecuador (Pichincha). |
| `arana2006` | Arana et al. (2006) Rev. Inv. Vet. Perú 17(2) | 10.15381/rivep.v17i2.1519 | Introducción, párrafo 2, tras `watanabe2017`: intervalos parto–primer servicio y servicio–concepción en vacas del Mantaro (alarga el retraso). Crossref fecha 2012 (depósito); el volumen 17 es de 2006. |

### 3b. Retorno de la IA o del germoplasma mejorado (estudios causales en pequeños productores)

| Clave | Referencia | DOI | Frase o sección |
|---|---|---|---|
| `lemma2023` | Lemma et al. (2023) Cogent Soc. Sci. 9 | 10.1080/23311886.2023.2194735 | Introducción, párrafo 2: estudios de impacto de la IA con puntaje de propensión y adopción binaria. |
| `gururaj2026` | Gururaj et al. (2026) Front. Genet. 16 | 10.3389/fgene.2025.1713072 | Misma frase: impacto causal del germoplasma mejorado (búfalo Murrah, India). |
| `leroy2016` | Leroy et al. (2016) Animal 10:262–273 | 10.1017/S175173111500213X | Introducción, párrafo 1, o Discussion 4.3: la sostenibilidad del cruzamiento depende de alimento, servicios y adaptación. |
| `akzar2024` | Akzar, Peralta y Umberger (2024) IFAMR 27:478–508 | 10.22434/ifamr2022.0045 | Limitations: "Farms that abandoned insemination are counted as non-adopters" y Discussion 4.2 ("long-term users are survivors"): la desadopción es frecuente en lechería de pequeños productores. |

No encontré ningún estudio con DOI que estime el retorno en rendimiento de la IA con datos representativos en los Andes. Eso confirma el hueco que declara la introducción; conviene decirlo así ("we found no …").

### 3c. Edad al primer parto y vida productiva

| Clave | Referencia | DOI | Frase o sección |
|---|---|---|---|
| `ettema2004` | Ettema y Santos (2004) J. Dairy Sci. 87:2730–2742 | 10.3168/jds.S0022-0302(04)73400-1 | Introducción, párrafo 2, junto a `watanabe2017`: la edad al primer parto condiciona la primera lactancia y el ingreso. |
| `wathes2014` | Wathes et al. (2014) Animal 8:91–104 | 10.1017/S1751731114000755 | Misma frase y Discussion 4.2: la fertilidad de la vaquilla arrastra consecuencias sobre la producción de toda la vida. |
| `lecozler2008` | Le Cozler et al. (2008) Animal 2:1393–1404 | 10.1017/S1751731108002498 | Opcional; metas de primer parto (24 meses) frente a los 36–41 meses de los sistemas de pequeños productores. |

No encontré con DOI estudios de edad al primer parto o vida productiva en ganado de altura andino (solo tesis sin DOI de Chuquibambilla, Puno, y un artículo ecuatoriano de baja visibilidad). Para la hipoxia ya están `holt2007` y `claxton1996`; `arana2006` y `arana2021` (en `LITERATURA_PAPER1.md`) cubren la reproducción en altura.

## 4. Trabajos del grupo de autores

Búsqueda en ORCID (0009-0003-2385-5263, Vilca-Solorzano; 0000-0003-0834-6834, Torres-Cruz), OpenAlex (Ibáñez Quispe, 0000-0002-0277-4945; Yana Yucra, 0009-0003-6218-2735; Eduardo L. Fuentes Navarro, 0000-0001-9351-9853) y Crossref. Revisé unas 150 obras.

### Pertinentes (incluidas en el .bib)

| Clave | Obra | DOI | Por qué y dónde |
|---|---|---|---|
| `fuentesnavarro2015` | Fuentes Navarro et al. (2015) Agric. Syst. 132:145–156 | 10.1016/j.agsy.2014.10.003 | Lechería de pequeños productores andinos del Perú y mercados diferenciados. Discussion 4.3: "high-altitude adopters may differ in unrecorded market access and management \cite{duncan2013,fuentesnavarro2015}". Ya estaba anotado en `LITERATURA_PAPER1.md`. |
| `fuentes2014` | Fuentes et al. (2014) Trop. Anim. Health Prod. 46:1419–1426 | 10.1007/s11250-014-0658-6 | Prácticas de manejo y tipos de finca en los Andes peruanos. Methods 2.4, al definir "good milking practices" y prácticas de manejo como covariables, o Discussion 4.3. Las dos de Fuentes son sobre el mismo sistema que estudia el paper, publicadas en revistas indexadas, y un revisor no las vería como autocitación. **Citar las dos como máximo.** |

### No pertinentes (no incluidas)

| Obra | DOI | Razón |
|---|---|---|
| AgroYachay, SoftwareX 2026 (los cinco autores) | 10.1016/j.softx.2026.103037 | Plataforma IoT/LLM de apoyo a decisiones agrícolas; el visor de Earth Engine no se basa en ella. Citarla en "From estimates to decisions" sería autocitación sin función. |
| Frost prediction in the Peruvian Altiplano, IJACSA 2025 | 10.14569/IJACSA.2025.0160992 | Pronóstico de heladas; el paper usa días de helada de ERA5-Land, ya respaldados por `munozsabater2021`. No aporta al argumento. |
| Monthly temperature forecasting, Peruvian Altiplano, WJEB 2026 | 10.51847/zmqqeu22rp | Clima; no relacionado. |
| Blocked and hierarchical cross-validation… Peru's ENA (Vilca Apaza, Torres Cruz), Springer Proc. Phys. 2026 | 10.1007/978-3-032-20151-5_1 | Usa la ENA, pero para validación cruzada espacial de modelos predictivos; este paper hace inferencia, no predicción. Pertinencia débil; **no recomendada**. Solo si un revisor pregunta por dependencia espacial en la ENA. |
| Spatial latent heterogeneity… HMM in Peru; Bayesian CAR yields Southern Peru (Springer Proc. Phys. 2026) | 10.1007/978-3-032-20151-5_6; 10.1007/978-3-032-20151-5_4 | Sostenibilidad y rendimientos de cultivos; no lechería ni IA. |
| Fernandez, Fuentes Navarro et al., Dairy 2024 (metano entérico en el Perú) | 10.3390/dairy5040058 | Emisiones; no trata rendimiento por genética. |
| Remigio Lorenzo, …, Fuentes Navarro, Animal Genetics 2026 (beta-caseína en Brown Swiss y criollo) | 10.1002/age.70122 | Genética molecular; la ENA no registra raza. Solo si se describe la composición racial de la sierra, y aun así hay mejores fuentes (`alvarezgarcia2025`). |
| Fuentes et al., silvopastoriles y CLEANED en la Amazonía (Agrofor. Syst. 2019, 2025; TAHP 2022, 2023) y Compag 2016 (plantas lácteas) | varios | Otros sistemas (Amazonía) o temas (plantas de procesamiento). |
| Ibáñez Quispe: alpacas y llamas, antropometría en altura, agua, educación | varios | Ninguno es sobre bovinos lecheros. |
| Torres-Cruz, Vilca-Solorzano, Yana-Yucra: CITAE, HPC, exoplanetas, educación, salud, conjuntos de datos en Zenodo/Mendeley | varios | Fuera del tema. |

`gote2026` y `magaldilinhares2022`, ya citados, no son del grupo; están bien como citas de la revista.

## Resumen de conteo

- Datos: 7 nuevas (más `didan2021`, que ya existe).
- Métodos: 15 (las imprescindibles son `montgomery2018`, `heitjan1990`, `huttenlocher1990`, `cameron2015`, `mundlak1978`, `clarke2025`, `ma2020` y `oster2019`; las demás son opcionales).
- Dominio: 15.
- Grupo de autores: 2 pertinentes de unas 150 revisadas.
