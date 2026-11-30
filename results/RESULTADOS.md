# Resultados del Paper 1: cifras clave para el manuscrito

Generado por `R/17_resultados_md.R` el 29/11/2026 19:45 (hora de Lima). No editar a mano: se reescribe en cada corrida de `R/00_run_all.R`.

Convenciones: el resultado es log(litros por vaca y año), recortado al 1-99 dentro de cada ronda. Los coeficientes están en puntos logarítmicos; el porcentaje es 100·(exp(b) − 1). EE = error estándar agrupado por UPM dentro de ronda, salvo que se diga bootstrap. "FE" = efectos fijos de distrito y año; "ponderado" = factor de expansión. Solo personas naturales (las empresas son otro marco muestral). Son diferenciales condicionales en cortes transversales, no efectos causales.

# Revisión: análisis nuevos (nov. 2026)

Respuesta a la revisión independiente. Script `R/25_revision.R` (B = 200 réplicas bootstrap por UPM dentro de ronda, bosques de 2 000 árboles, semilla fija); decisiones en `docs/DECISIONES_ROBUSTEZ.md`. Tabla resumen: `25_resumen_robustez.csv` / `.tex` (`tab:robust-new`).

## R1. Confusión territorial: distrito en vez de departamento (`25_geo_distrito.csv`, `tab:geo-district`)

Propensión logit con efectos fijos de distrito y ronda (`feglm`), modelos de resultado por brazo con efectos fijos de distrito y ronda, en los distritos con adoptantes y no adoptantes (18 672 productores, 3 703 de 3 722 adoptantes de IA). El bosque recibe Y.hat y W.hat de esos modelos (ajuste cruzado por UPM).

| Estimador | Departamento (actual) | Distrito (nuevo) |
|---|---|---|
| AIPW ATT | 29,7 % [IC 95 %: 18,3 a 42,1 %] | 20,6 % [IC 95 %: 6,1 a 37,1 %] |
| IPWRA ATT | 32,9 % [IC 95 %: 22,9 a 43,8 %] | 22,9 % [IC 95 %: 12,8 a 33,8 %] |
| Bosque causal ATT | 38,6 % [IC 95 %: 26,9 a 51,3 %] | 9,1 % [IC 95 %: -11,2 a 34,0 %] |
| AIPW ATE | 38,7 % [IC 95 %: 27,5 a 51,0 %] | 20,1 % [IC 95 %: 9,5 a 31,7 %] |
| IPWRA ATE | 40,8 % [IC 95 %: 31,6 a 50,7 %] | 25,7 % [IC 95 %: 17,4 a 34,6 %] |
| Bosque causal ATE | 42,8 % [IC 95 %: 28,0 a 59,2 %] | 19,0 % [IC 95 %: -10,0 a 57,3 %] |

Referencia: regresión con efectos fijos de distrito 23,0 % (sin ponderar) y 29,8 % (ponderada); diseño completo con departamento 43,7 %. El mismo MCO ponderado con efectos fijos de departamento da 43,7 %: la distancia entre 23-30 % y 44 % viene del control geográfico, no del estimador.

Tramos de años, IPWRA ATT con un logit por tramo (`25_gps_tramos_distrito.csv`, `tab:gps-district`):

| Tramo | GPS multinomial, depto. (10_) | IPWRA binario, depto. | IPWRA binario, distrito |
|---|---|---|---|
| 0-2 | 25,7 % [IC 95 %: 13,0 a 39,9 %] | 20,4 % [IC 95 %: 1,1 a 43,4 %] | 23,2 % [IC 95 %: 1,9 a 48,8 %] |
| 3-5 | 38,5 % [IC 95 %: 24,5 a 54,0 %] | 36,5 % [IC 95 %: 22,8 a 51,8 %] | 27,7 % [IC 95 %: 15,5 a 41,2 %] |
| 6-10 | 41,2 % [IC 95 %: 26,7 a 57,4 %] | 30,7 % [IC 95 %: 18,7 a 43,9 %] | 16,2 % [IC 95 %: 4,7 a 29,1 %] |
| 11+ | 47,3 % [IC 95 %: 30,4 a 66,5 %] | 36,1 % [IC 95 %: 23,2 a 50,3 %] | 18,3 % [IC 95 %: 4,7 a 33,7 %] |

## R2. Solo controles previos a la adopción (`25_preadopcion.csv`, `tab:preadoption`)

Previos: log del hato, log(1 + años en la actividad), efectos fijos de distrito y ronda. Completa: además forraje, concentrado, sales, ordeño, registros, rotación, vacunas, asistencia, asociación, crédito y reproductores.

| Término | Completa, FE | Completa, ponderado | Previos + reproductores, FE | Previos + reproductores, ponderado | Solo previos, FE | Solo previos, ponderado |
|---|---|---|---|---|---|---|
| IA (binaria) | 23,0 % (0,019) | 29,8 % (0,036) | 29,2 % (0,019) | 36,0 % (0,039) | 42,5 % (0,019) | 49,0 % (0,035) |
| IA 0-2 años | 5,2 % (0,037) | 19,6 % (0,099) | 8,1 % (0,037) | 21,6 % (0,102) | 17,8 % (0,037) | 30,8 % (0,101) |
| IA 3-5 años | 21,9 % (0,030) | 35,5 % (0,051) | 27,1 % (0,030) | 41,3 % (0,054) | 39,4 % (0,030) | 54,9 % (0,057) |
| IA 6-10 años | 26,5 % (0,028) | 28,1 % (0,043) | 31,9 % (0,028) | 33,4 % (0,044) | 46,5 % (0,028) | 48,9 % (0,045) |
| IA 11+ años | 32,7 % (0,027) | 32,3 % (0,045) | 42,2 % (0,028) | 43,4 % (0,045) | 57,4 % (0,027) | 56,0 % (0,046) |

- Diseño completo con departamento y controles previos + reproductores: 51,5 % [IC 95 %: 40,9 a 63,0 %] (frente a 43,7 % con la especificación completa).

## R3. Superposición: recorte de la propensión a [0,05; 0,95] (`25_superposicion_recorte.csv`, `tab:overlap-trim`)

- Logit (AIPW/IPWRA), departamento: 52,1 % bajo 0,05 y 0,1 % sobre 0,95; se recorta el 52,2 % de los productores y el 7,6 % de los adoptantes.
- Logit (AIPW/IPWRA), distrito: 45,1 % bajo 0,05 y 0,9 % sobre 0,95; se recorta el 46,0 % de los productores y el 12,1 % de los adoptantes.
- Causal forest W.hat, departamento: 46,3 % bajo 0,05 y 0,0 % sobre 0,95; se recorta el 46,3 % de los productores y el 6,2 % de los adoptantes.
- Causal forest W.hat, distrito: 45,7 % bajo 0,05 y 1,4 % sobre 0,95; se recorta el 47,1 % de los productores y el 17,1 % de los adoptantes.

| Estimador | Depto., sin recorte | Depto., recortado | Distrito, sin recorte | Distrito, recortado |
|---|---|---|---|---|
| AIPW ATT | 29,7 % [IC 95 %: 18,3 a 42,1 %] | 31,4 % [IC 95 %: 20,3 a 43,5 %] | 20,6 % [IC 95 %: 6,1 a 37,1 %] | 24,0 % [IC 95 %: 9,3 a 40,8 %] |
| IPWRA ATT | 32,9 % [IC 95 %: 22,9 a 43,8 %] | 32,7 % [IC 95 %: 22,2 a 44,2 %] | 22,9 % [IC 95 %: 12,8 a 33,8 %] | 23,6 % [IC 95 %: 13,4 a 34,7 %] |
| Bosque causal ATT | 38,6 % [IC 95 %: 26,9 a 51,3 %] | 37,9 % [IC 95 %: 25,6 a 51,5 %] | 9,1 % [IC 95 %: -11,2 a 34,0 %] | 30,5 % [IC 95 %: 14,7 a 48,5 %] |
| AIPW ATE | 38,7 % [IC 95 %: 27,5 a 51,0 %] | 36,0 % [IC 95 %: 25,7 a 47,2 %] | 20,1 % [IC 95 %: 9,5 a 31,7 %] | 25,2 % [IC 95 %: 13,8 a 37,6 %] |
| IPWRA ATE | 40,8 % [IC 95 %: 31,6 a 50,7 %] | 35,7 % [IC 95 %: 25,7 a 46,5 %] | 25,7 % [IC 95 %: 17,4 a 34,6 %] | 24,9 % [IC 95 %: 15,4 a 35,3 %] |
| Bosque causal ATE | 42,8 % [IC 95 %: 28,0 a 59,2 %] | 42,7 % [IC 95 %: 29,4 a 57,3 %] | 19,0 % [IC 95 %: -10,0 a 57,3 %] | 46,9 % [IC 95 %: 17,3 a 84,0 %] |

- Estimandos defendibles: el **ATT** (la propensión de los adoptantes no llega a 1) y el **ATE recortado** (población de superposición). El ATE sin recortar extrapola a casi la mitad de la muestra con propensión < 0,05 y no debe ser cifra principal.

## R4. Amontonamiento de los años declarados (`25_anios_distribucion.csv`, `25_amontonamiento.csv`, `tab:years-heaping`, `tab:heaping`)

- 54,3 % de los adoptantes de IA declara exactamente 5, 10, 15 o 20 años (5: 16,9 %; 10: 20,4 %; 15: 8,1 %; 20: 8,9 %). Índice tipo Whipple (3-32 años) = 363 (100 sin amontonamiento, 500 todo en múltiplos de 5).

| Especificación | Tramo 1 | Tramo 2 | Tramo 3 | Tramo 4 |
|---|---|---|---|---|
| Tramos originales, FE | 0-2: 5,2 % (0,037; n = 525) | 3-5: 21,9 % (0,030; n = 978) | 6-10: 26,5 % (0,028; n = 1040) | 11+: 32,7 % (0,027; n = 1182) |
| Tramos originales, ponderado | 0-2: 19,6 % (0,099; n = 525) | 3-5: 35,5 % (0,051; n = 978) | 6-10: 28,1 % (0,043; n = 1040) | 11+: 32,3 % (0,045; n = 1182) |
| Tramos 0-3, 4-7, 8-12, 13+, FE | 0-3: 7,4 % (0,032; n = 727) | 4-7: 25,5 % (0,032; n = 908) | 8-12: 25,2 % (0,027; n = 970) | 13+: 33,0 % (0,028; n = 1120) |
| Tramos 0-3, 4-7, 8-12, 13+, ponderado | 0-3: 28,3 % (0,079; n = 727) | 4-7: 30,5 % (0,046; n = 908) | 8-12: 27,9 % (0,041; n = 970) | 13+: 32,1 % (0,045; n = 1120) |
| Originales sin 5, 10, 15, 20, FE | 0-2: 5,9 % (0,037; n = 525) | 3-5: 14,7 % (0,047; n = 349) | 6-10: 22,6 % (0,051; n = 281) | 11+: 27,1 % (0,037; n = 549) |
| Originales sin 5, 10, 15, 20, ponderado | 0-2: 21,1 % (0,100; n = 525) | 3-5: 33,1 % (0,085; n = 349) | 6-10: 19,0 % (0,078; n = 281) | 11+: 26,2 % (0,060; n = 549) |
| Originales sin múltiplos de 5, FE | 0-2: 5,4 % (0,037; n = 525) | 3-5: 14,2 % (0,047; n = 349) | 6-10: 22,0 % (0,051; n = 281) | 11+: 23,6 % (0,048; n = 264) |
| Originales sin múltiplos de 5, ponderado | 0-2: 20,9 % (0,102; n = 525) | 3-5: 33,0 % (0,085; n = 349) | 6-10: 18,7 % (0,079; n = 281) | 11+: 19,6 % (0,069; n = 264) |
| Alternativos sin 5, 10, 15, 20, FE | 0-3: 8,0 % (0,032; n = 727) | 4-7: 24,5 % (0,056; n = 279) | 8-12: 16,0 % (0,048; n = 211) | 13+: 27,2 % (0,040; n = 487) |
| Alternativos sin 5, 10, 15, 20, ponderado | 0-3: 28,7 % (0,079; n = 727) | 4-7: 20,1 % (0,071; n = 279) | 8-12: 12,8 % (0,079; n = 211) | 13+: 24,9 % (0,063; n = 487) |

## R5. Recorte del rendimiento en 03_ (`03_rendimiento.csv`, `03_rendimiento_recorte_comparacion.csv`)

`R/03_descriptivos.R` recorta ahora al 1-99 de cada ronda (antes, global). Rendimiento medio por ronda, por ronda frente a global (L/vaca/año): 2015: 778 frente a 776 (0,3 %); 2016: 786 frente a 776 (1,3 %); 2017: 765 frente a 767 (-0,3 %); 2018: 794 frente a 789 (0,6 %); 2019: 1 004 frente a 1 007 (-0,3 %); 2021: 787 frente a 802 (-1,9 %); 2022: 820 frente a 853 (-3,9 %); 2023: 778 frente a 786 (-1,0 %); 2024: 840 frente a 831 (1,1 %); 2025: 963 frente a 961 (0,2 %). La mayor diferencia es -3,9 % en 2022. Los modelos (08_ en adelante) ya usaban el recorte por ronda: no cambia ningún coeficiente. Se regeneró `fig_series`.

## R6. Retorno al precio de los adoptantes y como rango (`13_retorno_rango.csv`, `tab:returns-range`)

- Precio de los adoptantes de IA que venden: S/ 1,434 por litro (todos los vendedores: S/ 1,522).
- IA, FE, unweighted (lower bound): 190 L/vaca/año; S/ 272 por vaca y año [217; 327]; S/ 815 por unidad con 3 vacas en ordeño [651; 980].
- IA, FE, weighted (upper bound): 245 L/vaca/año; S/ 352 por vaca y año [243; 460]; S/ 1 055 por unidad con 3 vacas en ordeño [730; 1 380].
- Reproductores, FE, unweighted (lower bound): 216 L/vaca/año; S/ 340 por vaca y año [300; 379]; S/ 679 por unidad con 2 vacas en ordeño [600; 758].
- Reproductores, FE, weighted (upper bound): 227 L/vaca/año; S/ 356 por vaca y año [277; 436]; S/ 713 por unidad con 2 vacas en ordeño [554; 871].

## R7. Flujo de datos y tamaños de muestra (`flujo_datos.csv`, `flujo_n_estimadores.csv`)

- Paso 07 corregido: 2014 sí pregunta mejoramiento genético (P501A_16), pero su capítulo 400B no trae producción de leche, así que ningún registro de 2014 llega al paso 5; 2021 no pregunta genética.
- Step 9: complete controls (svyglm, survey design): 28 370.
- FE regressions (district + year): singletons dropped: 28 229 (141 menos).
- AIPW / IPWRA / GPS: drop farms without altitude band: 28 334 (36 menos).
- Causal forest: also drop farms without NDVI or frost data: 28 333 (37 menos).
- Step 10: AI adopters with years since adoption: 3 725.
- AI adopters in the AIPW sample (altitude available): 3 722 (3 menos).
- Old vs recent, department FE: singleton department dropped: 3 724 (1 menos).
- Old vs recent, district FE: singleton districts dropped: 3 507 (218 menos).

## R8. Error estándar: UPM repetidas y nivel de agrupación (`25_errores_estandar.csv`, `25_upm_repetidas.csv`, `tab:clusters`)

- 2015-2019: 2 514 UPM; 1 805 (71,8 %) aparecen en dos o más rondas.
- 2022-2025: 12 038 UPM; 0 (0,0 %) aparecen en dos o más rondas.
- 2015-2025: 14 259 UPM; 1 856 (13,0 %) aparecen en dos o más rondas.
- AI, 2022-2025, FE, agrupado por PSU within round (12 038 grupos): EE 0,019 (1,0 veces el EE por UPM-ronda), 23,0 % [IC 95 %: 18,4 a 27,7 %].
- AI, 2022-2025, FE, agrupado por PSU (across rounds) (12 038 grupos): EE 0,019 (1,0 veces el EE por UPM-ronda), 23,0 % [IC 95 %: 18,4 a 27,7 %].
- AI, 2022-2025, FE, agrupado por District (1 496 grupos): EE 0,021 (1,1 veces el EE por UPM-ronda), 23,0 % [IC 95 %: 17,9 a 28,3 %].
- AI, 2022-2025, FE weighted, agrupado por PSU within round (12 038 grupos): EE 0,036 (1,0 veces el EE por UPM-ronda), 29,8 % [IC 95 %: 20,9 a 39,3 %].
- AI, 2022-2025, FE weighted, agrupado por PSU (across rounds) (12 038 grupos): EE 0,036 (1,0 veces el EE por UPM-ronda), 29,8 % [IC 95 %: 20,9 a 39,3 %].
- AI, 2022-2025, FE weighted, agrupado por District (1 496 grupos): EE 0,037 (1,0 veces el EE por UPM-ronda), 29,8 % [IC 95 %: 20,7 a 39,5 %].
- Any technique, 2015-2019, FE, agrupado por PSU within round (6 266 grupos): EE 0,015 (1,0 veces el EE por UPM-ronda), 26,1 % [IC 95 %: 22,5 a 29,8 %].
- Any technique, 2015-2019, FE, agrupado por PSU (across rounds) (2 514 grupos): EE 0,016 (1,1 veces el EE por UPM-ronda), 26,1 % [IC 95 %: 22,3 a 30,0 %].
- Any technique, 2015-2019, FE, agrupado por District (1 125 grupos): EE 0,017 (1,2 veces el EE por UPM-ronda), 26,1 % [IC 95 %: 21,9 a 30,4 %].
- Any technique, 2015-2019, FE weighted, agrupado por PSU within round (6 266 grupos): EE 0,016 (1,0 veces el EE por UPM-ronda), 28,4 % [IC 95 %: 24,4 a 32,6 %].
- Any technique, 2015-2019, FE weighted, agrupado por PSU (across rounds) (2 514 grupos): EE 0,017 (1,1 veces el EE por UPM-ronda), 28,4 % [IC 95 %: 24,1 a 32,8 %].
- Any technique, 2015-2019, FE weighted, agrupado por District (1 125 grupos): EE 0,018 (1,1 veces el EE por UPM-ronda), 28,4 % [IC 95 %: 23,9 a 33,0 %].

## Qué conclusión cambia

1. **La cifra de 43,7 % (diseño completo, efectos fijos de departamento) no es defendible como diferencial principal.** Es confusión territorial: el MCO ponderado con departamento da lo mismo (43,7 %) y, al controlar por distrito, AIPW ATT 20,6 % [IC 95 %: 6,1 a 37,1 %] e IPWRA ATT 22,9 % [IC 95 %: 12,8 a 33,8 %] coinciden con la regresión con efectos fijos de distrito (23,0-29,8 %). Los ATT con departamento (29,7-38,6 %) y el bosque con departamento (ATE 42,8 %) sobrestiman. Rango defendible del diferencial de la IA: alrededor de 20-30 %.
2. **El bosque causal con distrito es inestable sin recorte** (ATT 9,1 % [IC 95 %: -11,2 a 34,0 %]): las propensiones con efectos fijos de distrito llegan a 0 y 1. Recortado a [0,05; 0,95] da ATT 30,5 % [IC 95 %: 14,7 a 48,5 %], compatible con los demás. No conviene presentar el bosque como la estimación central.
3. **Superposición.** Con propensión logit por departamento se recorta el 52,2 % de la muestra; el ATT cambia poco (29,7 a 31,4 % con departamento; 20,6 a 24,0 % con distrito). Reportar ATT y ATE recortado; el ATE sin recortar no.
4. **Mediadores.** Con solo controles previos el diferencial sube (29,2 % sin ponderar y 36,0 % ponderado, con reproductores; 42,5 % y 49,0 % sin ellos). La especificación completa da, por tanto, un diferencial «neto» de prácticas que pueden ser canales de la IA; el diferencial total asociado está más cerca de 30-36 %. El signo y la significación no cambian.
5. **Maduración: la conclusión se debilita.** Con efectos fijos sin ponderar el primer tramo es menor en todas las variantes (tramos originales 5,2 / 21,9 / 26,5 / 32,7 %; alternativos 7,4 / 25,5 / 25,2 / 33,0 %; sin 5, 10, 15, 20: 5,9 / 14,7 / 22,6 / 27,1 %). Pero ponderado el primer tramo ya no es menor (alternativos 28,3 / 30,5 / 27,9 / 32,1 %), y con propensión por distrito el perfil es plano o decreciente (IPWRA 23,2 / 27,7 / 16,2 / 18,3 %). Lo robusto es que los adoptantes recientes (0-3 años) muestran un diferencial menor en la estimación sin ponderar; un aumento sostenido con los años no se sostiene, y el amontonamiento (54,3 % en 5, 10, 15 y 20) impide leer la forma fina de la curva.
6. **Retorno.** Al precio de los adoptantes de IA (S/ 1,43) el ingreso bruto adicional va de S/ 272 a S/ 352 por vaca y año (S/ 815 a S/ 1 055 por unidad con 3 vacas en ordeño); antes se citaba S/ 373 por vaca al precio de todos los vendedores.
7. **Sin cambios:** el recorte por ronda en 03_ mueve la serie descriptiva como máximo 3,9 % y no toca los modelos; agrupar por distrito multiplica el EE por 1,0-1,2 y no cambia ninguna significación.

---

## Software y datos

- R version 4.6.2 (2026-10-29); grf 2.6.1, fixest 0.14.2, survey 4.5, data.table 1.18.4, haven 2.5.5, nnet 7.3.21, ggplot2 4.0.3, faperu 0.4.4.9000. Earth Engine: earthengine-api del entorno `06.-TiticacaTransparency_S2Landsat/.venv`, proyecto black-display-445217-p3.
- Microdatos ENA del INEI (portal de microdatos, <https://proyectos.inei.gob.pe/microdatos/>), copiados del caché central el 28/11/2026. Fecha de modificación de los archivos en el caché (la que traen los ZIP del INEI o la de descarga; el caché no guarda otra fecha): 2014: 23/11/2026; 2015: 23/11/2026; 2016: 23/11/2026; 2017: 23/11/2026; 2018: 23/11/2026; 2019: 23/11/2026; 2021: 23/11/2026; 2022: 23/11/2026; 2023: 23/11/2026; 2024: 23/11/2026; 2025: 23/11/2026.
- Detalle completo de versiones en `results/logs/*_sessionInfo.txt`.

# A. Datos y resultados econométricos

## 1. Datos y muestra (`results/tables/flujo_datos.csv`, `08_muestra.csv`)

- Paso 1. Rows in chapter 400B (all livestock by-products): 290 459 registros.
- Paso 2. Cow-milk producers (P411B = 1), one row per farm: 66 828 registros.
- Paso 3. Linked to chapter 500AB (practices): 66 825 registros.
- Paso 4. Natural persons with complete design (strata, PSU, weight): 64 075 registros.
- Paso 5. With milk output and cows milked (yield defined): 58 804 registros.
- Paso 6. Yield within 1st-99th percentile of the round: 58 133 registros.
- Paso 7. Genetic-improvement question answered (2014: asked, but no milk output; 2021: not asked): 53 361 registros.
- Paso 8. Complete controls, 2015-2019 model (single genetic question): 24 991 registros.
- Paso 9. Complete controls, 2022-2025 models (AI, sires, embryos): 28 370 registros.
- Paso 10. of which AI adopters with years since adoption: 3 725 registros.
- Paso 11. Altitude measured at the sample point (INEI 2014-18, SRTM 2023-25): 44 363 registros.
- Paso 12. With farm-gate milk price (sellers): 22 488 registros.
- Validación de la altitud SRTM contra la altitud del INEI en 12 460 conglomerados 2014-2018: correlación 0,9996, diferencia absoluta mediana 8 m, percentil 90 22 m (`08_altitud_validacion.csv`).
- Teledetección por distrito y ronda (`data/external/clima/clima_distrito_ronda.csv`, 20 790 distrito-ronda): NDVI de estación seca medio 0,375 (rango 0,019 a 0,868); días de helada por año, media 33,6 (máximo 286). Faltantes: NDVI 11, heladas 0.

## 2. Descriptivos 2022-2025 por adopción de IA (`08_descriptivos.csv`, `.tex`)

| Variable | Sin IA (EE) | Con IA (EE) | p |
|---|---|---|---|
| Milk yield (L/cow/year) | 824 (16) | 1 155 (50) | p < 0,001 |
| Cows milked | 2,6 (0,1) | 3,5 (0,1) | p < 0,001 |
| Cattle head | 7,7 (0,2) | 9,1 (0,4) | p < 0,001 |
| Improved sires | 0,294 (0,009) | 0,749 (0,024) | p < 0,001 |
| Stores forage | 0,270 (0,010) | 0,661 (0,026) | p < 0,001 |
| Concentrate feed | 0,156 (0,007) | 0,396 (0,031) | p < 0,001 |
| Mineral supplements | 0,458 (0,012) | 0,635 (0,027) | p < 0,001 |
| Good milking practices | 0,302 (0,014) | 0,401 (0,026) | p < 0,001 |
| Production records | 0,009 (0,002) | 0,074 (0,009) | p < 0,001 |
| Paddock rotation | 0,448 (0,013) | 0,484 (0,032) | p = 0,287 |
| Vaccinates | 0,619 (0,013) | 0,714 (0,020) | p < 0,001 |
| Technical assistance (3 y) | 0,030 (0,003) | 0,084 (0,020) | p = 0,007 |
| Member of association | 0,074 (0,005) | 0,178 (0,016) | p < 0,001 |
| Obtained credit (12 m) | 0,087 (0,005) | 0,160 (0,013) | p < 0,001 |
| Altitude (m) | 3 074 (21) | 3 484 (38) | p < 0,001 |
| Milk price (S/ per L) | 1,542 (0,014) | 1,434 (0,023) | p < 0,001 |

Proporciones como fracción (0-1). Rendimiento en L/vaca/año; precio en S/ por litro vendido.

## 3. Diferencial condicional (`09_diferencial.csv`, `.tex`)

- (1) AI & sires, FE, IA: 0,207 (EE 0,019; p < 0,001), 23,0 %; n = 28 229.
- (1) AI & sires, FE, reproductores mejorados: 0,246 (EE 0,013; p < 0,001), 27,9 %; n = 28 229.
- (2) AI & sires, FE weighted, IA: 0,261 (EE 0,036; p < 0,001), 29,8 %; n = 28 229.
- (2) AI & sires, FE weighted, reproductores mejorados: 0,257 (EE 0,026; p < 0,001), 29,3 %; n = 28 229.
- (4) Any technique, FE, alguna técnica: 0,293 (EE 0,013; p < 0,001), 34,0 %; n = 28 229.
- (5) Any technique, FE weighted, alguna técnica: 0,314 (EE 0,025; p < 0,001), 36,8 %; n = 28 229.
- (6) Any technique 2015-19, FE, alguna técnica: 0,232 (EE 0,015; p < 0,001), 26,1 %; n = 24 904.
- (7) Any technique 2015-19, FE weighted, alguna técnica: 0,250 (EE 0,016; p < 0,001), 28,4 %; n = 24 904.
- (3) AI & sires, survey design, dept FE, IA: 0,362 (EE 0,035; p < 0,001), 43,7 %; n = 28 370.
- (3) AI & sires, survey design, dept FE, reproductores mejorados: 0,287 (EE 0,028; p < 0,001), 33,2 %; n = 28 370.
- Controles en el modelo (1): forraje 0,051 (0,016); balanceado 0,107 (0,014); ordeno 0,079 (0,013); asist_tec -0,021 (0,027); asociado 0,100 (0,018); credito 0,093 (0,015).

## 4. Curva de maduración (`10_tramos.csv`, `10_tramos.tex`, figura `fig_maduracion`)

Diferencial frente a no adoptantes de la técnica, por años desde la adopción:

| Técnica, modelo | 0-2 años | 3-5 | 6-10 | 11+ |
|---|---|---|---|---|
| AI, FE | 0,051 (0,037), 5,2 %, n=525 | 0,198 (0,030), 21,9 %, n=978 | 0,235 (0,028), 26,5 %, n=1040 | 0,283 (0,027), 32,7 %, n=1182 |
| AI, FE weighted | 0,179 (0,099), 19,6 %, n=525 | 0,304 (0,051), 35,5 %, n=978 | 0,248 (0,043), 28,1 %, n=1040 | 0,280 (0,045), 32,3 %, n=1182 |
| Improved sires, FE | 0,149 (0,030), 16,1 %, n=854 | 0,236 (0,020), 26,6 %, n=2230 | 0,257 (0,018), 29,3 %, n=2969 | 0,264 (0,016), 30,3 %, n=5230 |
| Improved sires, FE weighted | 0,179 (0,084), 19,5 %, n=854 | 0,289 (0,038), 33,5 %, n=2230 | 0,235 (0,032), 26,5 %, n=2969 | 0,272 (0,036), 31,2 %, n=5230 |
| AI, GPS multinomial + IPW + ajuste (bootstrap, B=200) | 0,229 (0,055), 25,7 % | 0,325 (0,054), 38,5 % | 0,345 (0,055), 41,2 % | 0,388 (0,062), 47,3 % |

- Salto de 0-2 a 3-5 años con IA, AI, FE: diferencia 0,147 (EE 0,043; p < 0,001) (`10_tramos_prueba_salto.csv`).
- Salto de 0-2 a 3-5 años con IA, AI, FE weighted: diferencia 0,125 (EE 0,098; p = 0,201) (`10_tramos_prueba_salto.csv`).

### Antiguos (3+ años) contra recientes (0-2), solo adoptantes (`10_antiguos_recientes.csv`, `.tex`)

- AI adopters, district FE: 0,204 (EE 0,042; p < 0,001), 22,7 %; n = 3 507.
- AI adopters, district FE, weighted: 0,176 (EE 0,095; p = 0,064), 19,3 %; n = 3 507.
- AI adopters, department FE: 0,301 (EE 0,042; p < 0,001), 35,1 %; n = 3 724.
- AI adopters, department FE, weighted: 0,221 (EE 0,088; p = 0,012), 24,7 %; n = 3 724.
- Sire adopters, district FE: 0,097 (EE 0,031; p = 0,002), 10,1 %; n = 11 026.
- Sire adopters, district FE, weighted: 0,075 (EE 0,086; p = 0,388), 7,7 %; n = 11 026.
- Sire adopters, department FE: 0,131 (EE 0,034; p < 0,001), 14,0 %; n = 11 283.
- Sire adopters, department FE, weighted: 0,008 (EE 0,102; p = 0,938), 0,8 %; n = 11 283.

### Estimadores doblemente robustos para IA (`10_aipw.csv`, `.tex`; balance en `10_balance.csv`)

- AIPW ATE: 0,327 (EE 0,043; p < 0,001), 38,7 % [IC 95 %: 27,5 a 51,0 %]; bootstrap B = 200, n = 28 334, tratados = 3 722.
- AIPW ATT: 0,260 (EE 0,047; p < 0,001), 29,7 % [IC 95 %: 18,3 a 42,1 %]; bootstrap B = 200, n = 28 334, tratados = 3 722.
- IPWRA ATT: 0,285 (EE 0,040; p < 0,001), 32,9 % [IC 95 %: 22,9 a 43,8 %]; bootstrap B = 200, n = 28 334, tratados = 3 722.
- IPWRA ATE: 0,343 (EE 0,035; p < 0,001), 40,8 % [IC 95 %: 31,6 a 50,7 %]; bootstrap B = 200, n = 28 334, tratados = 3 722.
- Balance: máxima diferencia estandarizada absoluta antes de pesos 1,046, después de pesos ATT 0,208.

### Dosis-respuesta continua entre adoptantes de IA (`10_dosis_respuesta.csv`, figura `fig_maduracion` c)

Rendimiento esperado relativo a 1 año de adopción (Hirano-Imbens, GPS normal sobre log(1+años); bootstrap B = 200, n = 3 722):

- 1 años: 0,0 % [0,0; 0,0]; nivel 743 L/vaca/año.
- 2 años: 2,1 % [-14,7; 22,2]; nivel 759 L/vaca/año.
- 3 años: 5,6 % [-18,6; 37,1]; nivel 785 L/vaca/año.
- 4 años: 9,5 % [-16,9; 44,1]; nivel 814 L/vaca/año.
- 5 años: 13,5 % [-12,8; 47,7]; nivel 844 L/vaca/año.
- 7 años: 21,7 % [-3,8; 54,0]; nivel 905 L/vaca/año.
- 10 años: 30,9 % [3,2; 66,1]; nivel 973 L/vaca/año.
- 15 años: 33,5 % [1,9; 75,0]; nivel 992 L/vaca/año.
- 20 años: 27,9 % [-3,3; 69,2]; nivel 951 L/vaca/año.
- 25 años: 21,4 % [-9,8; 63,5]; nivel 903 L/vaca/año.

## 5. Heterogeneidad (`11_heterogeneidad.csv`, `11_maduracion_grupos.csv`, `11_pruebas_igualdad.csv`, figura `fig_heterogeneidad`)

- Altitude, AI, 2300-3500 m: 0,176 (EE 0,033; p < 0,001), 19,3 %; productores 10 019, adoptantes de IA 841.
- Altitude, Improved sires, 2300-3500 m: 0,250 (EE 0,021; p < 0,001), 28,4 %; productores 10 019, adoptantes de IA 841.
- Altitude, AI, <2300 m: 0,151 (EE 0,048; p = 0,002), 16,3 %; productores 5 686, adoptantes de IA 612.
- Altitude, Improved sires, <2300 m: 0,131 (EE 0,031; p < 0,001), 14,0 %; productores 5 686, adoptantes de IA 612.
- Altitude, AI, >3500 m: 0,239 (EE 0,026; p < 0,001), 27,0 %; productores 12 629, adoptantes de IA 2 269.
- Altitude, Improved sires, >3500 m: 0,284 (EE 0,017; p < 0,001), 32,9 %; productores 12 629, adoptantes de IA 2 269.
- Altitude, weighted, AI, 2300-3500 m: 0,174 (EE 0,060; p = 0,004), 19,0 %; productores 10 019, adoptantes de IA 841.
- Altitude, weighted, Improved sires, 2300-3500 m: 0,209 (EE 0,034; p < 0,001), 23,3 %; productores 10 019, adoptantes de IA 841.
- Altitude, weighted, AI, <2300 m: 0,142 (EE 0,082; p = 0,083), 15,3 %; productores 5 686, adoptantes de IA 612.
- Altitude, weighted, Improved sires, <2300 m: 0,100 (EE 0,064; p = 0,117), 10,5 %; productores 5 686, adoptantes de IA 612.
- Altitude, weighted, AI, >3500 m: 0,313 (EE 0,047; p < 0,001), 36,8 %; productores 12 629, adoptantes de IA 2 269.
- Altitude, weighted, Improved sires, >3500 m: 0,333 (EE 0,038; p < 0,001), 39,5 %; productores 12 629, adoptantes de IA 2 269.
- Stored forage, AI, No stored forage: 0,199 (EE 0,028; p < 0,001), 22,0 %; productores 19 130, adoptantes de IA 1 270.
- Stored forage, Improved sires, No stored forage: 0,237 (EE 0,016; p < 0,001), 26,8 %; productores 19 130, adoptantes de IA 1 270.
- Stored forage, AI, Stores forage: 0,210 (EE 0,024; p < 0,001), 23,4 %; productores 9 240, adoptantes de IA 2 455.
- Stored forage, Improved sires, Stores forage: 0,262 (EE 0,019; p < 0,001), 30,0 %; productores 9 240, adoptantes de IA 2 455.
- Stored forage, weighted, AI, No stored forage: 0,249 (EE 0,048; p < 0,001), 28,3 %; productores 19 130, adoptantes de IA 1 270.
- Stored forage, weighted, Improved sires, No stored forage: 0,190 (EE 0,027; p < 0,001), 20,9 %; productores 19 130, adoptantes de IA 1 270.
- Stored forage, weighted, AI, Stores forage: 0,257 (EE 0,047; p < 0,001), 29,3 %; productores 9 240, adoptantes de IA 2 455.
- Stored forage, weighted, Improved sires, Stores forage: 0,362 (EE 0,051; p < 0,001), 43,6 %; productores 9 240, adoptantes de IA 2 455.
- Puno, AI, Puno: 0,234 (EE 0,033; p < 0,001), 26,4 %; productores 3 783, adoptantes de IA 1 514.
- Puno, Improved sires, Puno: 0,289 (EE 0,031; p < 0,001), 33,5 %; productores 3 783, adoptantes de IA 1 514.
- Puno, AI, Rest of Peru: 0,189 (EE 0,024; p < 0,001), 20,9 %; productores 24 587, adoptantes de IA 2 211.
- Puno, Improved sires, Rest of Peru: 0,239 (EE 0,014; p < 0,001), 27,0 %; productores 24 587, adoptantes de IA 2 211.
- Puno, weighted, AI, Puno: 0,258 (EE 0,050; p < 0,001), 29,4 %; productores 3 783, adoptantes de IA 1 514.
- Puno, weighted, Improved sires, Puno: 0,319 (EE 0,054; p < 0,001), 37,6 %; productores 3 783, adoptantes de IA 1 514.
- Puno, weighted, AI, Rest of Peru: 0,256 (EE 0,050; p < 0,001), 29,1 %; productores 24 587, adoptantes de IA 2 211.
- Puno, weighted, Improved sires, Rest of Peru: 0,241 (EE 0,030; p < 0,001), 27,3 %; productores 24 587, adoptantes de IA 2 211.

Pruebas de igualdad entre grupos (valor p):

- Altitude: IA p = 0,159; reproductores p < 0,001.
- Altitude, weighted: IA p = 0,078; reproductores p = 0,003.
- Stored forage: IA p = 0,743; reproductores p = 0,294.
- Stored forage, weighted: IA p = 0,896; reproductores p = 0,004.
- Puno: IA p = 0,268; reproductores p = 0,136.
- Puno, weighted: IA p = 0,974; reproductores p = 0,215.

Maduración por grupo (recientes y antiguos con IA contra no adoptantes; FE sin ponderar):

- Altitude, 2300-3500 m, old: 0,234 (EE 0,035; p < 0,001), 26,4 %; adoptantes 703.
- Altitude, 2300-3500 m, recent: -0,079 (EE 0,069; p = 0,251), -7,6 %; adoptantes 138.
- Altitude, <2300 m, old: 0,103 (EE 0,050; p = 0,042), 10,8 %; adoptantes 535.
- Altitude, <2300 m, recent: 0,081 (EE 0,101; p = 0,418), 8,5 %; adoptantes 77.
- Altitude, >3500 m, old: 0,281 (EE 0,027; p < 0,001), 32,5 %; adoptantes 1959.
- Altitude, >3500 m, recent: 0,110 (EE 0,047; p = 0,019), 11,6 %; adoptantes 310.
- Altitude, <2300 m, old minus recent: 0,021 (EE 0,108; p = 0,844), 2,2 %.
- Altitude, 2300-3500 m, old minus recent: 0,313 (EE 0,073; p < 0,001), 36,8 %.
- Altitude, >3500 m, old minus recent: 0,172 (EE 0,048; p < 0,001), 18,8 %.
- Stored forage, No stored forage, old: 0,227 (EE 0,031; p < 0,001), 25,5 %; adoptantes 1048.
- Stored forage, No stored forage, recent: 0,065 (EE 0,054; p = 0,231), 6,7 %; adoptantes 222.
- Stored forage, Stores forage, old: 0,246 (EE 0,024; p < 0,001), 27,9 %; adoptantes 2152.
- Stored forage, Stores forage, recent: 0,043 (EE 0,048; p = 0,370), 4,4 %; adoptantes 303.
- Stored forage, No stored forage, old minus recent: 0,162 (EE 0,059; p = 0,006), 17,6 %.
- Stored forage, Stores forage, old minus recent: 0,204 (EE 0,049; p < 0,001), 22,6 %.
- Puno, Puno, old: 0,274 (EE 0,033; p < 0,001), 31,6 %; adoptantes 1348.
- Puno, Puno, recent: 0,083 (EE 0,063; p = 0,184), 8,7 %; adoptantes 166.
- Puno, Rest of Peru, old: 0,221 (EE 0,026; p < 0,001), 24,7 %; adoptantes 1852.
- Puno, Rest of Peru, recent: 0,040 (EE 0,045; p = 0,371), 4,1 %; adoptantes 359.
- Puno, Rest of Peru, old minus recent: 0,180 (EE 0,048; p < 0,001), 19,8 %.
- Puno, Puno, old minus recent: 0,191 (EE 0,062; p = 0,002), 21,1 %.

## 6. Brecha decil superior - mediana (`12_descomposicion.csv`, `.tex`, figura `fig_descomposicion`)

- gap: 1,095 puntos log (EE 0,040), 100,0 % de la brecha (EE 0,0).
- Feeding: 0,021 puntos log (EE 0,011), 1,9 % de la brecha (EE 0,9).
- Genetics: 0,095 puntos log (EE 0,021), 8,6 % de la brecha (EE 1,8).
- Herd size: 0,019 puntos log (EE 0,007), 1,7 % de la brecha (EE 0,6).
- Management: 0,020 puntos log (EE 0,008), 1,8 % de la brecha (EE 0,7).
- Services: 0,010 puntos log (EE 0,005), 0,9 % de la brecha (EE 0,5).
- Territory and round: 0,163 puntos log (EE 0,037), 14,9 % de la brecha (EE 3,1).
- Unexplained: 0,768 puntos log (EE 0,032), 70,2 % de la brecha (EE 2,9).
- gen_ia: 0,033 puntos log (EE 0,013), 3,0 % de la brecha (EE 1,1).
- gen_repr: 0,055 puntos log (EE 0,012), 5,0 % de la brecha (EE 1,1).

Regresiones RIF (`12_rif.csv`, `.tex`), efecto parcial incondicional:

- gen_ia: mediana 0,295 (0,051); percentil 90 0,237 (0,065).
- gen_repr: mediana 0,408 (0,042); percentil 90 0,214 (0,042).
- forraje: mediana 0,061 (0,046); percentil 90 0,037 (0,044).
- balanceado: mediana 0,188 (0,047); percentil 90 0,120 (0,058).
- ordeno: mediana 0,109 (0,043); percentil 90 0,066 (0,033).

## 7. Retorno bruto en soles (`13_retorno.csv`, `.tex`; precio en `13_precio.csv`)

- Precio medio de la leche vendida 2022-2025, todos los vendedores: S/ 1,522 por litro (EE 0,012), 12 048 vendedores.
- Precio medio de la leche vendida 2022-2025, adoptantes de IA: S/ 1,434 por litro (EE 0,023), 2 630 vendedores.
- Precio medio de la leche vendida 2022-2025, adoptantes de reproductores mejorados: S/ 1,569 por litro (EE 0,023), 5 374 vendedores.
- Desde la revisión de nov. 2026 el retorno se valora al precio de los adoptantes de cada técnica.
- AI, Binary, FE weighted (Table differential col. 2): 245 L/vaca/año (EE 39), S/ 352 por vaca y año (EE 55), S/ 1 055 por unidad con 3 vacas en ordeño (EE 166).
- AI, Binary, AIPW ATT: 244 L/vaca/año (EE 50), S/ 351 por vaca y año (EE 72), S/ 1 052 por unidad con 3 vacas en ordeño (EE 216).
- AI, Years since adoption 0-2, FE weighted: 161 L/vaca/año (EE 97), S/ 231 por vaca y año (EE 140), S/ 694 por unidad con 3 vacas en ordeño (EE 419).
- AI, Years since adoption 3-5, FE weighted: 292 L/vaca/año (EE 57), S/ 419 por vaca y año (EE 81), S/ 1 258 por unidad con 3 vacas en ordeño (EE 243).
- AI, Years since adoption 6-10, FE weighted: 232 L/vaca/año (EE 45), S/ 333 por vaca y año (EE 65), S/ 998 por unidad con 3 vacas en ordeño (EE 194).
- AI, Years since adoption 11+, FE weighted: 266 L/vaca/año (EE 49), S/ 382 por vaca y año (EE 70), S/ 1 145 por unidad con 3 vacas en ordeño (EE 210).
- Improved sires, Binary, FE weighted (Table differential col. 2): 227 L/vaca/año (EE 26), S/ 356 por vaca y año (EE 40), S/ 713 por unidad con 2 vacas en ordeño (EE 81).
- Improved sires, Years since adoption 0-2, FE weighted: 151 L/vaca/año (EE 78), S/ 238 por vaca y año (EE 122), S/ 475 por unidad con 2 vacas en ordeño (EE 244).
- Improved sires, Years since adoption 3-5, FE weighted: 259 L/vaca/año (EE 39), S/ 407 por vaca y año (EE 61), S/ 814 por unidad con 2 vacas en ordeño (EE 123).
- Improved sires, Years since adoption 6-10, FE weighted: 205 L/vaca/año (EE 31), S/ 322 por vaca y año (EE 49), S/ 644 por unidad con 2 vacas en ordeño (EE 98).
- Improved sires, Years since adoption 11+, FE weighted: 242 L/vaca/año (EE 37), S/ 379 por vaca y año (EE 58), S/ 759 por unidad con 2 vacas en ordeño (EE 115).
- Base: rendimiento de no adoptantes 824 L/vaca/año (IA). **No se resta costo**: la ENA no pregunta el costo de la inseminación ni del reproductor; es ingreso bruto adicional, nominal.

## 8. Robustez (`14_robustez.csv`, `.tex`)

- Any technique 2015-2025 (no 2021: not asked), gen_any: 0,284 (EE 0,015; p < 0,001), 32,9 %; n = 53 264.
- Any technique 2015-2025 without 2019, gen_any: 0,307 (EE 0,016; p < 0,001), 35,9 %; n = 48 626.
- Any technique 2015-2018 (without 2019), gen_any: 0,279 (EE 0,019; p < 0,001), 32,2 %; n = 20 266.
- Any technique 2022-2025, common controls, gen_any: 0,325 (EE 0,026; p < 0,001), 38,3 %; n = 28 229.
- Any technique x 2022+ (question change), gen_any: 0,280 (EE 0,016; p < 0,001), 32,3 %; n = 53 264.
- Any technique x 2022+ (question change), gen_any:post22: 0,009 (EE 0,028; p = 0,750), 0,9 %; n = 53 264.
- AI & sires, 2022 only (old design), gen_ia: 0,204 (EE 0,071; p = 0,004), 22,6 %; n = 4 175.
- AI & sires, 2022 only (old design), gen_repr: 0,228 (EE 0,048; p < 0,001), 25,7 %; n = 4 175.
- AI & sires, 2023-2025 (new design), gen_ia: 0,251 (EE 0,043; p < 0,001), 28,5 %; n = 23 868.
- AI & sires, 2023-2025 (new design), gen_repr: 0,266 (EE 0,031; p < 0,001), 30,5 %; n = 23 868.
- AI & sires x 2023+ (design break), gen_ia: 0,253 (EE 0,058; p < 0,001), 28,8 %; n = 28 229.
- AI & sires x 2023+ (design break), gen_repr: 0,250 (EE 0,044; p < 0,001), 28,4 %; n = 28 229.
- AI & sires x 2023+ (design break), gen_ia:post23: 0,010 (EE 0,067; p = 0,883), 1,0 %; n = 28 229.
- AI & sires x 2023+ (design break), post23:gen_repr: 0,009 (EE 0,053; p = 0,861), 0,9 %; n = 28 229.
- Old vs recent AI, 2022 only, dept FE, ia_antiguo: 0,308 (EE 0,126; p = 0,015), 36,1 %; n = 482.
- Old vs recent AI, 2023-2025, dept FE, ia_antiguo: 0,188 (EE 0,103; p = 0,069), 20,7 %; n = 3 242.
- AI & sires, round 2022, gen_ia: 0,204 (EE 0,071; p = 0,004), 22,6 %; n = 4 175.
- AI & sires, round 2022, gen_repr: 0,228 (EE 0,048; p < 0,001), 25,7 %; n = 4 175.
- AI & sires, round 2023, gen_ia: 0,140 (EE 0,050; p = 0,005), 15,0 %; n = 6 575.
- AI & sires, round 2023, gen_repr: 0,164 (EE 0,041; p < 0,001), 17,9 %; n = 6 575.
- AI & sires, round 2024, gen_ia: 0,274 (EE 0,094; p = 0,003), 31,5 %; n = 8 217.
- AI & sires, round 2024, gen_repr: 0,303 (EE 0,064; p < 0,001), 35,4 %; n = 8 217.
- AI & sires, round 2025, gen_ia: 0,155 (EE 0,063; p = 0,013), 16,8 %; n = 8 568.
- AI & sires, round 2025, gen_repr: 0,406 (EE 0,062; p < 0,001), 50,1 %; n = 8 568.
- Trim 5-95 within round, gen_ia: 0,253 (EE 0,035; p < 0,001), 28,8 %; n = 25 992.
- Trim 5-95 within round, gen_repr: 0,209 (EE 0,020; p < 0,001), 23,3 %; n = 25 992.
- Global 1-99 trim (pooled rounds), gen_ia: 0,262 (EE 0,039; p < 0,001), 30,0 %; n = 28 344.
- Global 1-99 trim (pooled rounds), gen_repr: 0,254 (EE 0,025; p < 0,001), 29,0 %; n = 28 344.
- Unweighted (reference), gen_ia: 0,207 (EE 0,019; p < 0,001), 23,0 %; n = 28 229.
- Unweighted (reference), gen_repr: 0,246 (EE 0,013; p < 0,001), 27,9 %; n = 28 229.
- Extended controls (experience, land, sown pasture, improved females), gen_ia: 0,232 (EE 0,036; p < 0,001), 26,1 %; n = 28 187.
- Extended controls (experience, land, sown pasture, improved females), gen_repr: 0,081 (EE 0,034; p = 0,016), 8,5 %; n = 28 187.
- Adding log cows milked, gen_ia: 0,243 (EE 0,036; p < 0,001), 27,5 %; n = 28 229.
- Adding log cows milked, gen_repr: 0,255 (EE 0,025; p < 0,001), 29,0 %; n = 28 229.
- Adding dry-season NDVI and frost days (district), gen_ia: 0,259 (EE 0,036; p < 0,001), 29,5 %; n = 28 229.
- Adding dry-season NDVI and frost days (district), gen_repr: 0,256 (EE 0,026; p < 0,001), 29,2 %; n = 28 229.
- Adding dry-season NDVI and frost days (district), ndvi_seco: -0,528 (EE 0,501; p = 0,292), -41,0 %; n = 28 229.
- Adding dry-season NDVI and frost days (district), heladas: -0,002 (EE 0,001; p = 0,058), -0,2 %; n = 28 229.
- Altitude bands, point altitude only (2023-2025), alt_banda::<2300 m:gen_ia: 0,181 (EE 0,097; p = 0,061), 19,9 %; n = 23 868.
- Altitude bands, point altitude only (2023-2025), alt_banda::2300-3500 m:gen_ia: 0,152 (EE 0,066; p = 0,021), 16,4 %; n = 23 868.
- Altitude bands, point altitude only (2023-2025), alt_banda::>3500 m:gen_ia: 0,302 (EE 0,058; p < 0,001), 35,2 %; n = 23 868.
- Altitude bands, point altitude only (2023-2025), alt_banda::<2300 m:gen_repr: 0,107 (EE 0,078; p = 0,169), 11,3 %; n = 23 868.
- Altitude bands, point altitude only (2023-2025), alt_banda::2300-3500 m:gen_repr: 0,237 (EE 0,038; p < 0,001), 26,7 %; n = 23 868.
- Altitude bands, point altitude only (2023-2025), alt_banda::>3500 m:gen_repr: 0,332 (EE 0,047; p < 0,001), 39,4 %; n = 23 868.

### Ronda 2019 (`14_diagnostico_2019.csv`)

- 2017: mínimo 10 L, p25 360 L, 21,9 % bajo 360 L, mediana de vacas 2.
- 2018: mínimo 1 L, p25 360 L, 20,7 % bajo 360 L, mediana de vacas 2.
- 2019: mínimo 360 L, p25 960 L, 0,0 % bajo 360 L, mediana de vacas 2.
- 2021: mínimo 8 L, p25 400 L, 19,6 % bajo 360 L, mediana de vacas 2.
- 2022: mínimo 1 L, p25 450 L, 19,7 % bajo 360 L, mediana de vacas 2.
- La ficha técnica 2019 (data/raw/ENA/2019/docs/03_FICHA_TECNICA_ENA_2019) fija para subproductos pecuarios el mismo periodo de referencia que 2018: últimos 12 meses. El salto no viene del periodo de referencia declarado; el corte en 360 litros sugiere un filtro o una regla de consistencia en la captura. Por eso la ronda 2019 se excluye en robustez.

### Sesgo de supervivencia: cohortes sintéticas de IA (`14_cohortes.csv`, `.tex`, sin figura: no interpretable por el amontonamiento de años)

| Cohorte | 2022 | 2023 | 2024 | 2025 |
|---|---|---|---|---|
| before 2010 | 3,02 (0,47) | 3,28 (0,52) | 3,38 (1,08) | 1,41 (0,23) |
| 2010-2014 | 2,92 (0,38) | 2,69 (0,48) | 1,84 (0,30) | 1,52 (0,33) |
| 2015-2017 | 2,90 (0,47) | 0,85 (0,32) | 0,50 (0,12) | 2,65 (0,35) |
| 2018-2019 | 1,62 (0,27) | 2,83 (0,52) | 2,88 (0,46) | 0,52 (0,16) |
| 2020-2021 | 2,33 (0,39) | 1,19 (0,27) | 1,20 (0,27) | 2,60 (0,50) |
| 2022-2023 | 0,00 (0,00) | 0,78 (0,21) | 3,10 (1,03) | 3,26 (0,98) |
| 2024-2025 | 0,00 (0,00) | 0,00 (0,00) | 0,07 (0,04) | 0,57 (0,19) |

Porcentaje de todos los productores de leche que hoy usan IA y la adoptaron en esa cohorte (EE). Si una cohorte pesa menos en rondas posteriores, hubo abandono o salida de la lechería; la ENA no identifica a quien abandonó (responde "no aplica"), así que los adoptantes antiguos son sobrevivientes.

# B. Aprendizaje automático causal (bosques causales, grf; `R/18_ml_causal.R`)

Bosques causales de 2 000 árboles con pesos de encuesta (sample.weights) y UPM como clusters; efectos promedio doblemente robustos (AIPW) sobre puntajes fuera de bolsa. Covariables: los controles econométricos, altitud, región, Puno, departamento, ronda, años en la actividad, superficie, pasto cultivado, NDVI de estación seca y días de helada por distrito.

## 9. Efecto promedio (`18_ml_ate.csv`)

- Causal forest, AI, ATE: 0,356 (EE 0,056; p < 0,001), 42,8 % [IC 95 %: 28,0 a 59,2 %]; n = 28 333.
- Causal forest, AI, ATT: 0,326 (EE 0,045; p < 0,001), 38,6 % [IC 95 %: 26,9 a 51,3 %]; n = 28 333.
- Causal forest, any technique, ATE: 0,330 (EE 0,029; p < 0,001), 39,1 % [IC 95 %: 31,4 a 47,2 %]; n = 28 333.
- Causal forest, any technique, ATT: 0,364 (EE 0,033; p < 0,001), 43,9 % [IC 95 %: 34,7 a 53,6 %]; n = 28 333.

## 10. Curva de maduración con bosques (`18_ml_tramos.csv`, figura `fig_maduracion` a)

Un bosque por tramo de años con IA contra no adoptantes; efecto en los tratados (ATT):

- 0-2 años: 0,187 (EE 0,137; p = 0,172), 20,5 % [-7,8; 57,5]; adoptantes 525.
- 3-5 años: 0,371 (EE 0,084; p < 0,001), 44,9 % [22,9; 70,9]; adoptantes 977.
- 6-10 años: 0,315 (EE 0,055; p < 0,001), 37,0 % [23,1; 52,5]; adoptantes 1038.
- 11+ años: 0,378 (EE 0,051; p < 0,001), 45,9 % [31,9; 61,4]; adoptantes 1182.
- El bosque multi-brazo (multi_arm_causal_forest) no identifica el tramo 0-2: la propensión mínima de ese brazo es 0 y su AIPW diverge (`18_ml_tramos_multibrazo.csv`). Por eso se usa un bosque por tramo con ATT.

## 11. Heterogeneidad (`18_ml_grupos.csv`, `18_ml_blp.csv`, `18_ml_importancia.csv`, `18_ml_calibracion.csv`; figuras `fig_heterogeneidad` b-c, `fig_importancia`)

- AI, Altitude, <2300 m: 0,276 (EE 0,093; p = 0,003), 31,8 %; n = 5 686.
- Any technique, Altitude, <2300 m: 0,135 (EE 0,070; p = 0,052), 14,5 %; n = 5 686.
- AI, Altitude, >3500 m: 0,384 (EE 0,099; p < 0,001), 46,8 %; n = 12 628.
- Any technique, Altitude, >3500 m: 0,419 (EE 0,040; p < 0,001), 52,1 %; n = 12 628.
- AI, Altitude, 2300-3500 m: 0,359 (EE 0,079; p < 0,001), 43,2 %; n = 10 019.
- Any technique, Altitude, 2300-3500 m: 0,312 (EE 0,050; p < 0,001), 36,7 %; n = 10 019.
- AI, Herd size, >10 head: 0,276 (EE 0,104; p = 0,008), 31,7 %; n = 7 543.
- Any technique, Herd size, >10 head: 0,328 (EE 0,052; p < 0,001), 38,8 %; n = 7 543.
- AI, Herd size, 1-3 head: 0,399 (EE 0,131; p = 0,002), 49,0 %; n = 7 821.
- Any technique, Herd size, 1-3 head: 0,364 (EE 0,055; p < 0,001), 43,9 %; n = 7 821.
- AI, Herd size, 4-10 head: 0,358 (EE 0,054; p < 0,001), 43,1 %; n = 12 969.
- Any technique, Herd size, 4-10 head: 0,305 (EE 0,041; p < 0,001), 35,7 %; n = 12 969.
- AI, Stored forage, No stored forage: 0,308 (EE 0,047; p < 0,001), 36,0 %; n = 19 102.
- Any technique, Stored forage, No stored forage: 0,263 (EE 0,036; p < 0,001), 30,1 %; n = 19 102.
- AI, Stored forage, Stores forage: 0,459 (EE 0,141; p = 0,001), 58,3 %; n = 9 231.
- Any technique, Stored forage, Stores forage: 0,473 (EE 0,050; p < 0,001), 60,5 %; n = 9 231.
- AI, Natural region, Amazon: 0,280 (EE 0,058; p < 0,001), 32,3 %; n = 2 195.
- Any technique, Natural region, Amazon: 0,016 (EE 0,097; p = 0,873), 1,6 %; n = 2 195.
- AI, Natural region, Coast: 0,513 (EE 0,093; p < 0,001), 67,0 %; n = 2 346.
- Any technique, Natural region, Coast: 0,277 (EE 0,167; p = 0,097), 31,9 %; n = 2 346.
- AI, Natural region, Highlands: 0,353 (EE 0,063; p < 0,001), 42,3 %; n = 23 792.
- Any technique, Natural region, Highlands: 0,356 (EE 0,030; p < 0,001), 42,8 %; n = 23 792.
- AI, Puno, Puno: 0,349 (EE 0,055; p < 0,001), 41,8 %; n = 3 782.
- Any technique, Puno, Puno: 0,499 (EE 0,058; p < 0,001), 64,8 %; n = 3 782.
- AI, Puno, Rest of Peru: 0,357 (EE 0,065; p < 0,001), 43,0 %; n = 24 551.
- Any technique, Puno, Rest of Peru: 0,298 (EE 0,033; p < 0,001), 34,7 %; n = 24 551.

Proyección lineal del efecto condicional (best_linear_projection; altitud por 1 000 m):

- AI, (Intercept): 0,329 (EE 0,383; p = 0,391).
- AI, altitud: 0,081 (EE 0,102; p = 0,426).
- AI, l_hato: -0,052 (EE 0,062; p = 0,397).
- AI, forraje: 0,156 (EE 0,168; p = 0,353).
- AI, balanceado: -0,051 (EE 0,134; p = 0,703).
- AI, costa: 0,339 (EE 0,252; p = 0,178).
- AI, selva: 0,231 (EE 0,254; p = 0,362).
- AI, puno: -0,115 (EE 0,254; p = 0,650).
- AI, ndvi_seco: -0,405 (EE 0,364; p = 0,266).
- AI, heladas: -0,001 (EE 0,001; p = 0,478).
- Any technique, (Intercept): 0,328 (EE 0,221; p = 0,137).
- Any technique, altitud: 0,039 (EE 0,050; p = 0,437).
- Any technique, l_hato: -0,032 (EE 0,036; p = 0,377).
- Any technique, forraje: 0,107 (EE 0,078; p = 0,169).
- Any technique, balanceado: 0,116 (EE 0,100; p = 0,246).
- Any technique, costa: 0,015 (EE 0,208; p = 0,942).
- Any technique, selva: -0,141 (EE 0,152; p = 0,354).
- Any technique, puno: 0,095 (EE 0,107; p = 0,370).
- Any technique, ndvi_seco: -0,281 (EE 0,247; p = 0,255).
- Any technique, heladas: -0,001 (EE 0,001; p = 0,619).

Importancia de variables (bosque de IA), las cinco primeras: heladas (0,204); altitud (0,183); ndvi_seco (0,140); l_sup (0,134); l_exper (0,070).

Calibración (test_calibration; coeficiente 1 = bien calibrado; el segundo término indica si hay heterogeneidad detectable):

- AI, mean.forest.prediction: 1,036 (EE 0,128; p < 0,001).
- AI, differential.forest.prediction: -0,574 (EE 0,325; p = 0,961).
- Any technique, mean.forest.prediction: 1,021 (EE 0,097; p < 0,001).
- Any technique, differential.forest.prediction: 0,691 (EE 0,171; p < 0,001).

## 12. Validación: superposición y sensibilidad por ronda (`18_ml_propensiones.csv`, figura `fig_superposicion`; `18_ml_por_ronda.csv`)

- AI: propensión estimada de los adoptantes entre 0,009 y 0,838; de los no adoptantes entre 0,006 y 0,867; 46,3 % de la muestra bajo 0,05.
- Any technique: propensión estimada de los adoptantes entre 0,068 y 0,985; de los no adoptantes entre 0,047 y 0,962; 0,0 % de la muestra bajo 0,05.
- AI, round 2022, ATE: 0,368 (EE 0,081; p < 0,001), 44,6 %; n = 4 317, adoptantes 479.
- AI, round 2022, ATT: 0,407 (EE 0,066; p < 0,001), 50,2 %; n = 4 317, adoptantes 479.
- AI, round 2023, ATE: 0,306 (EE 0,057; p < 0,001), 35,8 %; n = 6 803, adoptantes 881.
- AI, round 2023, ATT: 0,271 (EE 0,054; p < 0,001), 31,1 %; n = 6 803, adoptantes 881.
- AI, round 2024, ATE: 0,438 (EE 0,083; p < 0,001), 55,0 %; n = 8 433, adoptantes 1180.
- AI, round 2024, ATT: 0,335 (EE 0,077; p < 0,001), 39,8 %; n = 8 433, adoptantes 1180.
- AI, round 2025, ATE: 0,405 (EE 0,141; p = 0,004), 49,9 %; n = 8 780, adoptantes 1182.
- AI, round 2025, ATT: 0,294 (EE 0,091; p = 0,001), 34,1 %; n = 8 780, adoptantes 1182.

# C. Comparación entre econometría y aprendizaje automático (`18_ml_comparacion.csv`, `.tex`)

| Objetivo | Enfoque | Estimador | b (EE) | % [IC 95 %] |
|---|---|---|---|---|
| AI, conditional | Econometric | (1) AI & sires, FE | 0,207 (0,019) | 23,0 [18,4; 27,7] |
| AI, conditional | Econometric | (2) AI & sires, FE weighted | 0,261 (0,036) | 29,8 [20,9; 39,3] |
| AI, conditional | Econometric | (3) AI & sires, survey design, dept FE | 0,362 (0,035) | 43,7 [34,0; 54,0] |
| AI, ATE | Econometric | AIPW ATE | 0,327 (0,043) | 38,7 [27,5; 51,0] |
| AI, ATT | Econometric | AIPW ATT | 0,260 (0,047) | 29,7 [18,3; 42,1] |
| AI, ATT | Econometric | IPWRA ATT | 0,285 (0,040) | 32,9 [22,9; 43,8] |
| AI, ATE | Econometric | IPWRA ATE | 0,343 (0,035) | 40,8 [31,6; 50,7] |
| AI, ATE | Causal ML | Causal forest (AIPW) | 0,356 (0,056) | 42,8 [28,0; 59,2] |
| AI, ATT | Causal ML | Causal forest (AIPW) | 0,326 (0,045) | 38,6 [26,9; 51,3] |
| Any technique, conditional | Econometric | (4) Any technique, FE | 0,293 (0,013) | 34,0 [30,6; 37,5] |
| Any technique, conditional | Econometric | (5) Any technique, FE weighted | 0,314 (0,025) | 36,8 [30,2; 43,8] |
| Any technique, ATE | Causal ML | Causal forest (AIPW) | 0,330 (0,029) | 39,1 [31,4; 47,2] |
| Any technique, ATT | Causal ML | Causal forest (AIPW) | 0,364 (0,033) | 43,9 [34,7; 53,6] |
| AI 0-2 years | Econometric | FE weighted, years bins | 0,179 (0,099) | 19,6 [-1,5; 45,1] |
| AI 11+ years | Econometric | FE weighted, years bins | 0,280 (0,045) | 32,3 [21,2; 44,4] |
| AI 3-5 years | Econometric | FE weighted, years bins | 0,304 (0,051) | 35,5 [22,7; 49,6] |
| AI 6-10 years | Econometric | FE weighted, years bins | 0,248 (0,043) | 28,1 [17,8; 39,3] |
| AI 0-2 years | Econometric | GPS-IPW + RA | 0,229 (0,055) | 25,7 [13,0; 39,9] |
| AI 3-5 years | Econometric | GPS-IPW + RA | 0,325 (0,054) | 38,5 [24,5; 54,0] |
| AI 6-10 years | Econometric | GPS-IPW + RA | 0,345 (0,055) | 41,2 [26,7; 57,4] |
| AI 11+ years | Econometric | GPS-IPW + RA | 0,388 (0,062) | 47,3 [30,4; 66,5] |
| AI 0-2 years | Causal ML | Causal forest per bin (ATT) | 0,187 (0,137) | 20,5 [-7,8; 57,5] |
| AI 3-5 years | Causal ML | Causal forest per bin (ATT) | 0,371 (0,084) | 44,9 [22,9; 70,9] |
| AI 6-10 years | Causal ML | Causal forest per bin (ATT) | 0,315 (0,055) | 37,0 [23,1; 52,5] |
| AI 11+ years | Causal ML | Causal forest per bin (ATT) | 0,378 (0,051) | 45,9 [31,9; 61,4] |

# D. Límites

## 13. Lo que no se pudo estimar

- Retorno neto: falta el costo de la inseminación y de los reproductores (la ENA no lo pregunta).
- Efecto causal: no hay panel de productores ni variación exógena de la adopción.
- Años desde la adopción antes de 2022: la ENA 2014-2019 no los pregunta y 2021 no pregunta genética.
- Altitud en el punto para 2019, 2021 y 2022: el INEI no publica coordenadas; se usó la mediana distrital.
- Raza o composición genética del hato: la ENA no la registra.

## 14. Figuras (`results/figures/`, PDF y EPS vectoriales, PNG y TIFF a 1000 dpi)

- `fig_descomposicion`
- `fig_heterogeneidad`
- `fig_importancia`
- `fig_maduracion`
- `fig_mapa_peru`
- `fig_series`
- `fig_superposicion`
- `fig_workflow`
- `fig1_dosis_ia`
- `fig12_visor`
- `graphical_abstract`
