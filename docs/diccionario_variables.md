# Diccionario de las variables usadas

Nombres tal como vienen en los archivos del INEI, con la ronda en que aplican. La armonización
está en `R/01_base_leche.R` y `R/02_practicas.R`; los quiebres verificados están en
`results/tables/01_quiebres.csv` y `results/tables/02_cobertura_practicas.csv`.

## Identificación y diseño (capítulos 400B y 500AB)

| Variable construida | Origen 2014-2019 | Origen 2021-2022 | Origen 2023-2025 |
|---|---|---|---|
| `ubigeo` | `CCDD`+`CCPP`+`CCDI` | igual | igual |
| `upm` | `CONGLOMERADO` | `CONGLOMERADO` | `NSEGM` |
| `id_prod` | `NSELUA` | `NSELUA` | `ID_PROD` |
| `ua` | `UA` | `UA` | `UA` |
| `estrato` | `ESTRATO` | `DOMINIO` (no hay `ESTRATO`) | `ESTRATO` |
| `factor` | `FACTOR` | `FACTOR` | `FACTOR_PRODUCTOR` |
| `region` | `REGION` | `REGION` | `REGION` |
| `id_ua` | ubigeo-upm-id_prod-ua, une 400B con 500AB al 100 % | | |

## Leche (capítulo 400B)

| Variable | Origen | Nota |
|---|---|---|
| subproducto | `P411B` | 1 es leche de vaca en las once rondas; desde 2022 aparecen leche de oveja (11) y de búfala (12) |
| `prod_l` | `P412B_CANT_1` + `P412B_CANT_2`/10 | litros al año; no existe en 2014 |
| `um` | `P412B_UM` | siempre litro para la leche |
| `vacas` | `P417B` | vacas que dieron esa producción; no existe en 2014 |
| `rend` | `prod_l` / `vacas` | litros por vaca y año |
| `venta` | `P413B_CANT_1`, en 2014 `P413B` | cantidad destinada a venta |
| `hogar` | `P414B_ENT`, en 2014 `P414B` | consumo del hogar |
| `derivado` | `P415B_ENT`, en 2014 `P415B` | queso, yogur y otros derivados |
| `otros` | `P416B_ENT`, en 2014 `P416B` | donaciones, robo y otros |
| `precio_l` | `P413B_PREUNT_1` | precio unitario de venta |

## Mejoramiento genético y manejo (capítulo 500AB)

| Variable | Origen 2014-2019 | Origen 2022-2025 | Años de adopción |
|---|---|---|---|
| `gen_alguna` | `P501A_16`, una sola pregunta de mejoramiento genético | máximo de `16C`, `16D`, `16E` | |
| `gen_ia` | no se distingue | `P501A_16C`, inseminación artificial | `P501AA_16C` |
| `gen_repr` | no se distingue | `P501A_16D`, introducción de reproductores mejorados | `P501AA_16D` |
| `gen_emb` | no se distingue | `P501A_16E`, transferencia de embriones | `P501AA_16E` |
| `ordeno` | no se pregunta | `P501A_16F`, buenas prácticas de ordeño | `P501AA_16F` |
| `registros` | no se pregunta | `P501A_16A`, registros de producción y reproducción | `P501AA_16A` |
| `forraje` | `P501A_15` | `P501A_15` | `P501AA_15` |
| `balanceado` | no se pregunta | `P501A_15A` | `P501AA_15A` |
| `sales` | `P501A_14` | `P501A_14` | `P501AA_14` |
| `rotacion` | `P501A_17` | `P501A_17` | `P501AA_17` |
| `agua_cal` | `P501A_12` | `P501A_12` | `P501AA_12` |

La ronda 2021 solo trae seis prácticas, todas de pastos (`P501A_17` a `P501A_22`), y no pregunta
por mejoramiento genético ni por alimentación. Queda fuera de la serie de adopción.

El texto completo de las tres técnicas genéticas no está en las etiquetas de los `.dta`, que vienen
cortadas a 80 caracteres; se tomó del PDF `Diccionario_Datos_13_Cap500AB.pdf`.
