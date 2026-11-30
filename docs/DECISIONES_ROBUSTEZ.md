# Decisiones de robustez tras la revisión independiente (nov. 2026)

Script: `R/25_revision.R` (más cambios en `R/03_descriptivos.R`, `R/13_retorno.R`,
`R/14_robustez.R`, `R/16_flujo_datos.R`, `R/23_tablas_doble_columna.R` y
`R/17_resultados_md.R`). Las cifras están en `results/RESULTADOS.md`, sección
"Revisión: análisis nuevos", y en `results/tables/25_*.csv`.

## 1. Control por distrito en los estimadores con puntaje de propensión

**Problema.** La regresión con efectos fijos (FE) de distrito da 23,0 % para la
IA; con FE de departamento y diseño completo, 43,7 %. AIPW, IPWRA, el GPS
multinomial y el bosque causal solo controlaban por departamento
(`R/10_maduracion.R`, logit con dummies de departamento; `R/18_ml_causal.R`,
departamento como covariable ordinal). Si los distritos con más adopción
también tienen más rendimiento por razones propias (pastos, mercado, clima),
esos estimadores atribuyen a la IA parte de la diferencia territorial.

**Enfoque elegido: efectos fijos de distrito dentro de los modelos de
propensión y de resultado**, no solo la residualización.

- *Propensión*: logit con FE de distrito y de ronda, `fixest::feglm`
  (estimador de máxima verosimilitud con FE concentrados; 1 500 dummies en
  `glm` serían lentas e inestables). Se estima en los distritos con
  adoptantes y no adoptantes (563 de 1 496 distritos, 66 % de los productores
  y 99,5 % de los adoptantes de IA). En un distrito sin variación la
  propensión es 0 o 1 por construcción: no hay comparación posible dentro del
  distrito, y es exactamente la información que el FE de la regresión
  tampoco usa.
- *Resultado*: una regresión por brazo con FE de distrito y ronda
  (`feols`, `fixef.rm = "none"` para que cada distrito tenga su efecto fijo
  en ambos brazos).
- *IPWRA*: mínimos cuadrados ponderados con los pesos de odds (ATT) o de
  probabilidad inversa (ATE) y FE de distrito y ronda.
- *Bosque causal*: se le pasan `Y.hat` y `W.hat` calculados con esos modelos
  de FE de distrito (ortogonalización de Robinson), con ajuste cruzado en 5
  particiones por UPM-ronda; si el distrito de una observación no queda en
  la partición de ajuste se usa la predicción de la muestra completa (10 %
  de las propensiones, 0,5 % de los resultados). Las covariables de
  heterogeneidad del bosque no cambian.
- *Tramos de años*: el multinomial no admite 1 500 FE. Se estima un logit
  binario por tramo contra los no adoptantes (como el bosque por tramo de
  18_), con FE de distrito y ronda, y IPWRA ATT. Se repite el mismo
  estimador con FE de departamento para separar el efecto del cambio de
  método del efecto del cambio de control geográfico.

**Por qué no solo residualizar.** Pasar a un bosque o a un AIPW el resultado y
el tratamiento ya residualizados por FE de distrito (estimador parcialmente
lineal) da un efecto ponderado por la varianza condicional del tratamiento, no
el ATT ni el ATE. Con FE en los modelos de propensión y de resultado el
estimando sigue siendo el ATT o el ATE, pero de la población de distritos con
variación. En el bosque sí se usa la residualización porque grf la hace por
dentro con `Y.hat` y `W.hat` y sigue entregando ATE y ATT por AIPW.

**Lectura.** El ATT con distrito cubre casi a todos los adoptantes; el ATE con
distrito se refiere a los productores de los distritos con variación y no es
comparable uno a uno con el ATE nacional.

## 2. Controles que pueden ser mediadores

Forraje almacenado, concentrado, buenas prácticas de ordeño, registros y
rotación pueden ser consecuencia de la IA (el técnico que insemina también
recomienda alimentar mejor). Se estima la especificación solo con controles
previos a la adopción: log del hato, log(1 + años en la actividad), FE de
distrito y de ronda; con y sin reproductores mejorados (que es otra técnica
genética y puede ser complemento). El tamaño del hato también podría
responder a la adopción; se deja porque la revisión lo pide como previo y
porque sin él el rendimiento por vaca confunde escala.

## 3. Superposición

Se recorta a propensión en [0,05; 0,95] (Crump, Hotz, Imbens y Mitnik, 2009)
y se reestima en la muestra recortada. Estimandos defendibles: el ATT sin
recortar (exige solo propensión lejos de 1, y la de los adoptantes llega a
0,84 en el bosque con departamento) y el ATE recortado (población de
superposición). El ATE sin recortar extrapola los modelos de resultado a casi
la mitad de los productores, que casi no tienen chance de adoptar, y no debe
presentarse como cifra principal.

## 4. Amontonamiento de los años

54 % de los adoptantes declara exactamente 5, 10, 15 o 20 años. Se prueban
tramos 0-3, 4-7, 8-12, 13+ (los cortes caen lejos de los múltiplos de 5,
salvo 13+) y versiones que excluyen a los adoptantes que declaran 5, 10, 15 o
20 (y todos los múltiplos de 5). Los no adoptantes se conservan.

## 5. Recorte del rendimiento en 03_

`R/03_descriptivos.R` recortaba al 1-99 global; ahora recorta por ronda, como
`R/08_base_analitica.R` y como dice el texto. Solo cambian las tablas
descriptivas `03_*.csv` y la figura de series; los modelos (08_ en adelante)
ya usaban el recorte por ronda. La comparación está en
`03_rendimiento_recorte_comparacion.csv`. El recorte global queda como prueba
de robustez en 14_ ("Global 1-99 trim (pooled rounds)").

## 6. Retorno

Precio de los adoptantes que venden (S/ 1,43 por litro para la IA, frente a
S/ 1,52 de todos los vendedores) y rango entre el diferencial con FE sin
ponderar (cota baja) y ponderado (cota alta). Por unidad: mediana de vacas en
ordeño (P417B) de los adoptantes.

## 8. Errores estándar

Las UPM (distrito + código de UPM) no se repiten en 2022-2025, así que
agrupar por UPM-ronda o por UPM es lo mismo; en 2015-2019 el 72 % de las UPM
aparece en dos o más rondas. Se compara con agrupar por distrito (1 496
grupos en 2022-2025). Se descartó agrupar en dos vías distrito x ronda: con
4-5 rondas la dimensión ronda tiene muy pocos grupos.
