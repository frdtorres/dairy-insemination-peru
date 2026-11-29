# Planteamiento del paper

Fecha: 27 de noviembre de 2026, hora de Lima (UTC-5).

## Título de trabajo

**Returns to Genetic Improvement in Peruvian Smallholder Dairy: Adoption Timing, Altitude and the
Yield Gap, ENA 2014-2025.**

En español, para el trabajo interno: retornos del mejoramiento genético en la ganadería lechera
familiar del Perú: tiempo de adopción, altitud y brecha de rendimiento.

## Pregunta

El Estado peruano promueve la inseminación artificial y la introducción de reproductores mejorados
como la vía para cerrar la brecha de productividad lechera. Lo que no se sabe con datos oficiales
es **cuánto rinde esa inversión, cuánto tiempo tarda en rendir y en qué condiciones no rinde nada**.
Tres preguntas concretas:

1. ¿Cuánto más produce una vaca en una unidad agropecuaria que aplica mejoramiento genético, una
   vez que se tiene en cuenta el tamaño del hato, la alimentación, el manejo y la región?
2. ¿Cómo cambia ese diferencial con los **años desde la adopción**? La hipótesis es que la técnica
   no paga el primer año y recién se expresa cuando la descendencia entra en producción.
3. ¿El diferencial se sostiene donde el forraje y el agua son el límite, o la genética sin
   alimentación no sirve? Es la pregunta que decide si el programa debe ser de genética o de pastos.

## Por qué este tema y no otro

- No es el tema de anemia ni el de agricultura general, que están saturados ahora mismo.
- El grupo competidor conocido (Mendoza Zumaeta et al., 2026) trabaja la ENA de lácteos 2021-2024
  describiendo la producción. Aquí hay **once rondas**, el tiempo de adopción y el retorno
  económico, que son cosas que esa ventana no permite.
- La pregunta del tiempo de adopción solo se puede responder porque la ENA, desde 2022, pregunta
  "¿hace cuántos años la realiza?" para cada práctica. Es una variable retrospectiva que sustituye
  al panel de productores, que no existe.

## Datos, ya verificados en la caché local

Fuente única: Encuesta Nacional Agropecuaria del INEI, rondas 2014-2019 y 2021-2025 (no hubo 2020).

| Pieza | Capítulo | Qué da | Rondas útiles |
|---|---|---|---|
| Producción de leche | 400B | litros al año, vacas que la dieron, destino a venta, consumo del hogar y derivados, precio por litro | 2015-2025 para rendimiento; 2014 sin cantidades |
| Mejoramiento genético y manejo | 500AB | adopción de inseminación artificial, reproductores mejorados y transferencia de embriones, más alimentación, ordeño, registros y pastos, con años desde la adopción | binarios 2014-2019 y 2022-2025; años 2022-2025 |
| Inventario y mortalidad | 400A | cabezas por especie, muertes y sus causas (pobreza de pasturas, falta de forraje, acceso limitado al agua) | todas |

Tamaños reales obtenidos (sin ponderar):

- 66 828 registros de productores de leche de vaca en las once rondas, de 9 156 en 2025 a 4 442 en
  2022, en 1 129 distritos el último año.
- La unión del capítulo 400B con el 500AB sale al **100 %** en las once rondas con la clave de
  ubigeo, UPM, productor y unidad agropecuaria.
- Toda la producción de leche viene declarada en litros, sin unidades mezcladas.

## Primeras cifras, estimadas con el diseño muestral

Rendimiento por vaca y año, recortado al 1 y 99, con estrato, UPM y factor de cada ronda
(`results/tables/03_rendimiento.csv`): la media pasa de 776 litros en 2015 a 961 en 2025, con
mediana de 540 a 780. La mitad de las unidades no llega a 800 litros por vaca al año.

Adopción entre los productores de leche, ponderada (`results/tables/03_adopcion_leche.csv`):

| | 2022 | 2023 | 2024 | 2025 |
|---|---|---|---|---|
| Alguna técnica genética | 33,1 % | 40,2 % | 39,1 % | 40,7 % |
| Inseminación artificial | 12,8 % | 11,6 % | 13,0 % | 12,6 % |
| Reproductores mejorados | 28,5 % | 37,1 % | 35,4 % | 37,9 % |
| Transferencia de embriones | 3,1 % | 1,1 % | 2,1 % | 1,3 % |
| Almacena forraje | 31,2 % | 33,9 % | 32,5 % | 31,0 % |
| Registros de producción | 2,3 % | 2,5 % | 1,3 % | 1,3 % |

Diferencial bruto por inseminación artificial (`results/tables/03_rend_por_ia.csv`): en 2025,
1 308 litros por vaca con IA frente a 911 sin ella, una diferencia de 44 % que los errores estándar
del diseño (126 y 39) dejan lejos del azar. En 2024, 1 205 frente a 776.

Y el resultado que da forma al paper (`results/tables/03_rend_por_anios_ia.csv`), rendimiento medio
por tramo de años desde la adopción:

| Años con IA | 2022 | 2023 | 2024 | 2025 |
|---|---|---|---|---|
| Sin IA | 813 | 766 | 776 | 912 |
| 1-2 | 688 | 815 | 928 | 890 |
| 3-5 | 1 047 | 794 | 1 183 | 1 466 |
| 6-10 | 1 255 | 1 014 | 1 500 | 1 246 |
| 11 o más | 1 410 | 1 055 | 1 246 | 1 324 |

En tres de las cuatro rondas, quien adoptó hace uno o dos años **no rinde más que quien no adoptó**,
y el diferencial aparece desde el tercer año. Esa es la historia, y es una historia de política:
un programa evaluado al año siguiente de su desembolso se lee como un fracaso.

## Diseño de la estimación

1. Unidad: unidad agropecuaria con producción de leche de vaca y vacas en producción declaradas.
2. Resultado: logaritmo de litros por vaca al año.
3. Tratamiento: adopción de cada técnica genética y, por separado, tramos de años desde la adopción.
4. Controles: tamaño del hato, almacenamiento de forraje, alimento balanceado, sales minerales,
   buenas prácticas de ordeño, registros, rotación de canchas, región natural, departamento y año.
5. Inferencia siempre con el diseño de cada ronda: `DOMINIO` como estrato hasta 2022 y `ESTRATO`
   desde 2023, con `CONGLOMERADO` o `NSEGM` como UPM según la ronda, y solo la muestra de personas
   naturales, porque las empresas son otro marco y no traen estrato. El detalle está en
   `docs/REPORTE_PARA_FAPERU.md`.
6. Descomposición de la brecha: cuánto de la distancia entre el decil superior y la mediana explica
   la genética, cuánto la alimentación, cuánto el manejo y cuánto la región.
7. Retorno en soles: el capítulo 400B trae el precio por litro de la venta, así que el diferencial
   de litros se convierte en ingreso y se compara con el costo referencial de una inseminación.
8. Límite que se declara sin rodeos: son cortes transversales y la adopción es una decisión del
   productor. Lo que se estima es un diferencial condicional, no un efecto causal. Como contraste
   se reporta el mismo modelo con efectos fijos de distrito y año, y una comparación entre
   adoptantes recientes y antiguos, que es menos vulnerable a la selección que adoptantes contra
   no adoptantes.

## Revista

Primera opción **Agricultural Systems** (Q1, híbrida, se puede publicar por suscripción sin costo),
porque el trabajo es de sistema: genética, alimentación, manejo y ambiente juntos. Respaldos:
Tropical Animal Health and Production (Q2) y Livestock Science. La comparación de revistas se
guarda en `docs/revistas_candidatas.md` cuando se verifique en Scimago.

## Riesgos

- Que la selección de adoptantes sea tan fuerte que el diferencial no sea defendible. Mitigación:
  el contraste entre adoptantes recientes y antiguos, y el modelo con efectos fijos de distrito.
- Que el grupo competidor publique antes algo parecido. Mitigación: la serie larga y el tiempo de
  adopción no están en su ventana 2021-2024, y conviene citarlo.
- Que la ronda 2021 recortada obligue a dejarla fuera de la serie de adopción. Ya está previsto.
- Que la ronda 2019 tenga un periodo de referencia distinto: su primer cuartil de producción triplica
  al de 2018 y 2021 con el mismo número de vacas. Hay que confirmarlo en la ficha técnica antes de
  usarla en la tendencia.
