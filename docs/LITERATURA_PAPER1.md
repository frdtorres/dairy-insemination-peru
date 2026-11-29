# Literatura del Paper 1: el retraso antes de que pague el mejoramiento genético

Fecha: 28 de noviembre de 2026, hora de Lima (UTC-5).
Archivo BibTeX: `manuscript/references.bib` (60 entradas).

## Cómo se armó

1. Cada referencia se descargó **por DOI desde Crossref** (`api.crossref.org/works/<DOI>/transform/application/x-bibtex`).
   Ninguna se escribió de memoria. Lo que no resolvió en Crossref se descartó.
2. Para las referencias sin DOI conocido se buscó por título en Crossref (`query.bibliographic`) y solo se
   aceptó el registro cuando título, autor y revista coincidían.
3. Dos registros de *Econometrica* (Suri 2011; Firpo, Fortin y Lemieux 2009) vienen en Crossref sin autor ni
   título en el BibTeX; se completaron con el título que sí trae el JSON de Crossref y los autores conocidos.
4. Lo que se dice abajo en "qué hace" sale del título y del resumen de Crossref cuando existe. **Cuando no hubo
   resumen, la descripción es deliberadamente general** y conviene leer el artículo antes de citar un resultado
   concreto. Esas filas están marcadas con (\*).
5. Se descartaron por no ser necesarias o por quedar fuera de 60: Gunjal et al. (1997), Moreira López et al.
   (2009), Abebe y Alem (2025), Conley y Udry (2010), Altonji et al. (2005), Udo et al. (2011), Herrero et al.
   (2010), Kluve et al. (2012), Imbens y Wooldridge (2009). Todas resuelven en Crossref y se pueden recuperar.

Nota: el artículo de Ojango et al. (2016) es sobre **Tanzania, Kenia, India y Nicaragua**, no Etiopía. Es útil porque incluye un país
latinoamericano.

## 1. Adopción y retorno de la inseminación artificial y el mejoramiento genético en pequeños productores

| Referencia | DOI | Qué hace | Qué deja abierto |
|---|---|---|---|
| Galukande et al. (2013) | 10.1017/S2078633612000471 | Revisión del cruzamiento para leche en el trópico: logros, problemas y oportunidades | No mide cuánto tarda la respuesta en el rendimiento |
| Roschinsky et al. (2015) | 10.1017/S1751731114002079 | Experiencias de pequeños productores con el cruzamiento "de la introducción al impacto" (\*) | Es el más cercano en idea al retraso; no lo cuantifica con datos representativos |
| Rege et al. (2011) | 10.1016/j.livsci.2010.09.003 | Qué puede hacer la ciencia para un mejoramiento animal pro-pobre | Marco general; sin estimación de retornos |
| Marshall et al. (2019) | 10.3389/fgene.2019.00297 | Genómica ganadera en países en desarrollo, ejemplos africanos | Ningún ejemplo andino; no trata el tiempo de respuesta |
| Ojango et al. (2016) | 10.1017/s2078633616000096 | Sistemas lecheros y adopción de tecnologías genéticas en Tanzania, Kenia, India y Nicaragua; IA y cruzamiento son las más usadas; faltan datos de productividad por animal | Lo dice el propio resumen: falta información de productividad; nosotros la aportamos para el Perú |
| Bebe et al. (2003) | 10.1016/s0301-6226(03)00029-0 | Preferencias de raza y prácticas de cruzamiento en las tierras altas de Kenia (\*) | Adopción como elección de raza, no como tiempo |
| Kebebe et al. (2015) | 10.1016/j.agsy.2015.09.007 | Restricciones socioeconómicas y de política al desarrollo lechero en Etiopía (sistemas de innovación) | Sin efecto sobre rendimiento |
| Chagwiza et al. (2016) | 10.1016/j.foodpol.2016.01.008 | Pertenencia a cooperativas y desempeño lechero en Etiopía | La genética no es el tratamiento |
| Duncan et al. (2013) | 10.1017/S1751731113001602 | La calidad del mercado de leche condiciona la alimentación y el mejoramiento en la finca | Corte transversal; sin dimensión temporal de la adopción |
| Kabunga et al. (2017) | 10.1371/journal.pone.0187816 | Tenencia de vacas de raza mejorada y nutrición infantil en Uganda (análisis de vías) | Adopción binaria |
| Edirisinghe y Holloway (2015) | 10.1111/agec.12195 | Modela la adopción de vacas cruzadas como conteo, en Sri Lanka, con enfoque bayesiano | Intensidad de adopción, no antigüedad |
| Burke et al. (2015) | 10.1093/ajae/aav009 | Modelo de triple obstáculo de producción y participación en el mercado lechero de Kenia | No trata la genética |
| Espinoza-Ortega et al. (2007) | 10.1017/S0014479706004613 | Lechería de pequeña escala en el altiplano central de México: aspectos técnicos, económicos y sociales | Descriptivo |
| Martínez-García et al. (2013) | 10.1016/j.livsci.2012.10.007 | Factores de adopción de manejo mejorado de praderas en lechería de pequeña escala en México | Pastos, no genética |
| Watanabe et al. (2017) | 10.6090/jarq.51.357 | Edad al primer parto en vaquillas de pequeños productores de Malawi: mediana de 41 meses, 42 % de concepción al primer servicio | Da la base biológica del retraso: insemina hoy, primera lactancia de la hija en 3-4 años |
| Rendel y Robertson (1950) | 10.1007/BF02986789 | Ganancia genética en leche por selección en un hato cerrado; intervalo generacional | Clásico; contexto de hato comercial |
| Echevarría et al. (2014) | 10.15381/rivep.v13i2.7326 | Limitantes del comportamiento reproductivo y eficiencia de la IA en ganado lechero de Lima (\*) | Costa, no Andes; no mide rendimiento |
| Arana et al. (2021) | 10.15381/rivep.v32i3.20417 | Mortalidad embrionaria tardía en ganado lechero altoandino (\*) | Explica por qué el retraso puede alargarse en altura |

## 2. Heterogeneidad y selección en la adopción tecnológica

| Referencia | DOI | Qué hace | Qué deja abierto |
|---|---|---|---|
| Suri (2011) | 10.3982/ECTA7749 | Retornos heterogéneos del maíz híbrido en Kenia; los productores se seleccionan según su propio retorno | Por qué la brecha adoptante/no adoptante no es el efecto medio |
| Feder et al. (1985) | 10.1086/451461 | Revisión clásica de determinantes de adopción | Antigua; sin ganadería |
| Foster y Rosenzweig (1995) | 10.1086/601447 | Aprender haciendo y aprender de otros en la Revolución Verde | Un mecanismo rival al biológico: el gradiente por años puede ser aprendizaje |
| Michler et al. (2019) | 10.1093/ajae/aay050 | Rendimientos y ganancias en la adopción tecnológica | Cultivos, no leche |
| Takahashi et al. (2020) | 10.1111/agec.12539 | Revisión reciente de adopción, impacto y extensión | Marco general |

## 3. Brecha de rendimiento lechero

| Referencia | DOI | Qué hace | Qué deja abierto |
|---|---|---|---|
| Mayberry et al. (2017) | 10.1016/j.agsy.2017.04.007 | Brecha de rendimiento lechero alcanzable en Etiopía e India | Modelo, no encuesta; sin tiempo de adopción |
| Henderson et al. (2016) | 10.1016/j.agsy.2015.12.006 | Cerrar brechas a nivel de sistema en pequeños mixtos de África subsahariana | Sin Andes |
| van der Linden et al. (2015) | 10.1016/j.agsy.2015.06.007 | Marco de ecología de la producción para analizar brechas ganaderas | Conceptual |

## 4. Fronteras de eficiencia lechera en los Andes y América Latina

| Referencia | DOI | Qué hace | Qué deja abierto |
|---|---|---|---|
| Bravo-Ureta et al. (2007) | 10.1007/s11123-006-0025-3 | Metarregresión de estudios de eficiencia técnica agrícola | La genética no entra como tratamiento |
| Moreira y Bravo-Ureta (2010) | 10.1007/s11123-009-0144-8 | Metafrontera de fincas lecheras en Argentina, Chile y Uruguay | Cono Sur, no Andes |
| González-Flores et al. (2014) | 10.1016/j.foodpol.2013.09.014 | Mercados de alto valor y productividad en la Sierra ecuatoriana, frontera con corrección de selección | No es lechería genética |
| Torres-Inga et al. (2025) | 10.3390/agriculture16010017 | Eficiencia técnica (DEA) de fincas lecheras andinas de Ecuador, 2018-2024 | No separa la genética ni el tiempo de adopción |
| Quispe Coaquira et al. (2019) | 10.26867/se.2019.2.90 | Eficiencia productiva y económica de las microcuencas lecheras de Puno (\*) | Local; sin genética |

## 5. Ganadería altoandina y altitud

| Referencia | DOI | Qué hace | Qué deja abierto |
|---|---|---|---|
| Holt y Callan (2007) | 10.1016/j.cvfa.2007.08.001 | Prueba de presión arterial pulmonar para el mal de altura en bovinos | Clínico, no productivo |
| Claxton y Ortiz (1996) | 10.1007/bf02250734 | Parámetros hematológicos de Brown Swiss y Holstein en altura (\*) | No mide leche |
| Ga et al. (2026) | 10.3168/jds.2026-28421 | Adaptación a la altura y mortalidad en Holstein trasladadas (\*) | Contexto geográfico no verificado; leer antes de citar más allá del título |

## 6. Lechería peruana

| Referencia | DOI | Qué hace | Qué deja abierto |
|---|---|---|---|
| **Mendoza Zumaeta et al. (2026)** | 10.3390/agriculture16151648 | **Competidor directo.** Perfiles de sostenibilidad (MESMIS) de productores lecheros con la ENA 2021-2024, ponderados por diseño, 42 331 unidades, separando los marcos 2021-2022 y 2023-2024 | No estima retornos de la genética ni usa los años desde la adopción; ventana de 4 años |
| Fuentes Navarro et al. (2015) | 10.1016/j.agsy.2014.10.003 | Mercados diferenciados y relación entre procesadores y pequeños productores (Mantaro) | Estudio de caso |
| Paredes Mamani y Escobar-Mamani (2018) | 10.18271/ria.2018.329 | Ganadería y pobreza rural en Puno con ENAHO | No mide rendimiento ni genética |
| Bartl et al. (2009) | 10.1016/j.agsy.2009.05.003 | Evaluación económica de sistemas de doble propósito en la sierra central | Fincas modelo, no muestra nacional |
| Bartl et al. (2011) | 10.1016/j.jclepro.2011.04.010 | Análisis de ciclo de vida de la leche de pequeños productores en sierra y costa | Ambiental |

## 7. Métodos

| Referencia | DOI | Para qué se usa |
|---|---|---|
| Rosenbaum y Rubin (1983) | 10.1093/biomet/70.1.41 | Puntaje de propensión |
| Imbens (2000) | 10.1093/biomet/87.3.706 | Puntaje generalizado para tratamientos multivaluados |
| Hirano e Imbens (2004) | 10.1002/0470090456.ch7 | Puntaje generalizado para tratamiento continuo (dosis-respuesta) |
| Imai y van Dyk (2004) | 10.1198/016214504000001187 | Regímenes generales de tratamiento |
| Cattaneo (2010) | 10.1016/j.jeconom.2009.09.023 | Efectos de tratamiento multivaluado, eficiente semiparamétrico |
| Robins et al. (1994) | 10.1080/01621459.1994.10476818 | Base del estimador doblemente robusto |
| Wooldridge (2007) | 10.1016/j.jeconom.2007.02.002 | IPW y ajuste por regresión (IPWRA) |
| Glynn y Quinn (2010) | 10.1093/pan/mpp036 | Introducción al AIPW |
| Crump et al. (2009) | 10.1093/biomet/asn055 | Recorte por falta de soporte común |
| DuGoff et al. (2014) | 10.1111/1475-6773.12090 | Puntaje de propensión con encuestas complejas |
| Ridgeway et al. (2015) | 10.1515/jci-2014-0039 | Ídem, pesos de encuesta |
| Austin et al. (2018) | 10.1177/0962280216658920 | Emparejamiento por propensión y encuestas complejas |
| Oaxaca (1973); Blinder (1973) | 10.2307/2525981; 10.2307/144855 | Descomposición de brechas |
| Firpo, Fortin y Lemieux (2009) | 10.3982/ECTA6822 | Regresión RIF (cuantiles incondicionales) |
| Fortin, Lemieux y Firpo (2011) | 10.1016/S0169-7218(11)00407-2 | Métodos de descomposición |
| Lumley (2004; 2010) | 10.18637/jss.v009.i08; 10.1002/9780470580066 | Diseño muestral complejo en R (`survey`) |
| Solon et al. (2015) | 10.3368/jhr.50.2.301 | Cuándo y por qué ponderar en regresión |
| Abadie et al. (2023) | 10.1093/qje/qjac038 | Cuándo agrupar errores estándar |
| Oster (2019) | 10.1080/07350015.2016.1227711 | Cotas por selección en no observables |

## El hueco exacto que cubre este paper

1. **Nadie ha medido el retraso entre adoptar la IA y ver más leche en pequeños productores.** La literatura
   trata la adopción como sí/no (Kabunga et al., 2017; Duncan et al., 2013) o como número de vacas mejoradas
   (Edirisinghe y Holloway, 2015). La biología (Watanabe et al., 2017; Rendel y Robertson, 1950) dice que la
   respuesta no puede llegar antes de unos tres años, pero no se había contrastado con datos representativos.
2. **La ENA tiene, desde 2022, la pregunta "¿hace cuántos años la realiza?" para cada práctica**, que permite
   ese contraste a escala nacional. El competidor directo (Mendoza Zumaeta et al., 2026) usa la ENA 2021-2024 para
   perfiles de sostenibilidad y no usa esa variable ni estima retornos.
3. **La interacción genética × forraje × altitud** está argumentada en revisiones (Rege et al., 2011;
   Galukande et al., 2013; Roschinsky et al., 2015) y en fisiología de altura (Holt y Callan, 2007), pero no se ha
   estimado para los Andes con datos de encuesta.
4. **Ningún estudio de eficiencia andino** (González-Flores et al., 2014; Torres-Inga et al., 2025; Quispe
   Coaquira et al., 2019) trata la genética como una decisión con tiempo de maduración.

## Riesgo de originalidad

- En las búsquedas de Crossref ("years since adoption artificial insemination milk yield", "duration of adoption
  crossbred cows", "time lag returns dairy genetic improvement smallholder") **no apareció ningún trabajo que
  mida el retraso adopción→rendimiento**. Crossref no indexa todo (falta Scopus, Web of Science, SciELO completo y
  tesis); conviene repetir la búsqueda en Scopus y Google Scholar antes de enviar.
- El más cercano en idea es **Roschinsky et al. (2015)**, "from introduction to impact". Hay que leerlo completo:
  si contiene cifras de tiempo hasta el impacto, se cita como antecedente y la contribución se presenta como la
  primera medición con datos nacionales representativos.
- **Mendoza Zumaeta et al. (2026)** y su grupo publican en serie con la ENA. Si sacan un trabajo de adopción
  genética con la ENA 2022-2025, el hueco se cierra. La defensa es la variable de años desde la adopción y la
  serie 2014-2025.

## 8. Aprendizaje automático causal, teledetección y procesamiento de datos (añadido el 29/11/2026)

Añadido al reenfocar el paper hacia *Information Processing in Agriculture*. Todas se descargaron por DOI
(Crossref; DataCite para el producto MODIS).

| Referencia | DOI | Para qué se usa |
|---|---|---|
| Wager y Athey (2018) | 10.1080/01621459.2017.1319839 | Bosques causales, inferencia de efectos heterogéneos |
| Athey, Tibshirani y Wager (2019) | 10.1214/18-AOS1709 | Bosques aleatorios generalizados (grf), ecuación de momentos local |
| Athey y Wager (2019) | 10.1353/obs.2019.0001 | Puntajes doblemente robustos, prueba de calibración, aplicación |
| Chernozhukov et al. (2018) | 10.1111/ectj.12097 | Double/debiased ML, ajuste cruzado |
| Nie y Wager (2021) | 10.1093/biomet/asaa076 | R-learner (base de la ecuación de grf) |
| Künzel et al. (2019) | 10.1073/pnas.1804597116 | Metaaprendices (contexto; no citado todavía) |
| Athey e Imbens (2016) | 10.1073/pnas.1510489113 | Partición recursiva para efectos causales |
| Breiman (2001) | 10.1023/A:1010933404324 | Bosques aleatorios |
| Deines et al. (2019) | 10.1088/1748-9326/ab503b | **Aplicación agrícola de bosques causales** con satélites (labranza de conservación, EE. UU.) |
| Kakimoto et al. (2022) | 10.1016/j.compag.2022.107164 | **Aplicación agrícola**: bosque causal para manejo de insumos por sitio |
| Storm, Baylis y Heckelei (2020) | 10.1093/erae/jbz033 | ML en economía agrícola (revisión) |
| Farr et al. (2007) | 10.1029/2005RG000183 | SRTM |
| Gorelick et al. (2017) | 10.1016/j.rse.2017.06.031 | Google Earth Engine |
| Muñoz-Sabater et al. (2021) | 10.5194/essd-13-4349-2021 | ERA5-Land (días de helada) |
| Didan (2021) | 10.5067/MODIS/MOD13Q1.061 | MOD13Q1 NDVI [dataset] |
| **Gote et al. (2026), IPA** | 10.1016/j.inpa.2026.01.001 | CowBase: curación de datos de ordeño automático (ejemplo de formato de la revista) |
| **Magaldi Linhares et al. (2022), IPA** | 10.1016/j.inpa.2021.07.002 | Arquitectura para comparar datos de varios estudios de eficiencia alimenticia en lechería |
| **Kellengere Shankarnarayan y Ramakrishna (2020), IPA** | 10.1016/j.inpa.2020.01.001 | Big data en la agricultura india (no citado todavía) |

También se añadieron como software o datos: grf (10.32614/CRAN.package.grf), fixest
(10.32614/CRAN.package.fixest), R Core Team (sin DOI) y los microdatos de la ENA del INEI (con URL y fecha de
acceso pendiente).

Búsqueda en IPA (Crossref, ISSN 2214-3173): no apareció ningún artículo de la revista con bosques causales ni
con encuestas agropecuarias nacionales. Sí hay trabajos sobre adopción con encuestas de productores (Vishnu
2019; De la Peña 2024) y sobre datos lecheros (Gote 2026; Magaldi Linhares 2022; Mahato 2025). El paper
entra por "big data, minería y análisis de datos" y "sistemas de apoyo a la decisión".
