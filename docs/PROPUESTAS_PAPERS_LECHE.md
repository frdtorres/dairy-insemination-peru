# Propuestas de papers sobre leche con datos abiertos del INEI

Fecha: 28 de noviembre de 2026, hora de Lima (UTC-5).
Autor del planteamiento: VILCA SOLORZANO, Richar Andre. Para revisar con el Ing. Fred Torres Cruz.

## 1. Cómo se armó esta propuesta

1. **Literatura peruana**: se buscó todo lo publicado con ENA, ENAHO, ENDES y CENAGRO sobre vacunos,
   leche y lácteos (Crossref, OpenAlex, SciELO, repositorios). Cada DOI se comprobó.
2. **Literatura internacional 2015-2026**: siete temas de lechería de pequeños productores, para ver
   qué método se usa afuera y qué falta en los Andes.
3. **Datos locales**: se verificó en `datos/inei_microdatos/` qué variables existen de verdad y
   cuánta muestra hay en Puno.

Lo que sale de las tres: **hay huecos reales**, porque casi nadie ha usado la ENA para estudiar la
leche, y nadie ha unido la ENA con la ENDES o la ENAHO.

## 2. Qué ya está hecho (no repetir)

| Tema | Quién | Por qué no conviene |
|---|---|---|
| Vaso de Leche y desnutrición o anemia | Stifel y Alderman (2006); Vilca Mamani et al. (2023) **para Puno**; Pérez Ticse et al. (2025) | Saturado, y ya cubierto en Puno |
| Calidad y metales pesados en leche de Puno | Brousett-Minaya et al. (2015); Chui Betancur et al. (2026) | Trabajo de laboratorio, no de encuestas |
| Perfil nacional de sostenibilidad lechera con ENA 2021-2024 | **Mendoza Zumaeta et al. (2026)**, *Agriculture* | Es el competidor directo. El mismo grupo (Rituay, Aldea, Otoya, García, Campos) publica en serie con la ENA y métodos cuasiexperimentales. Hay que ir rápido |
| Ganadería y pobreza en Puno con ENAHO | Paredes Mamani y Escobar-Mamani (2018) | Ya hecho, con ENAHO 2004-2015 |
| Sanidad y vacunas con ENA, solo descriptivo | Pari Inca et al. (2026) | Solo cobertura |

## 3. Lo que los datos permiten (verificado)

| Encuesta | Lo lechero | Años | Muestra en Puno |
|---|---|---|---|
| **ENA** | Producción, vacas, rendimiento, **destino** (venta, autoconsumo, **queso y derivados**) con precio; mejoramiento genético **con años desde la adopción**; muertes de animales y sus causas; crédito, asistencia técnica, asociatividad; coordenadas del conglomerado (2014-2018) o del segmento (2023-2025) | 2014-2019, 2021-2025 | De 422 a 1 214 productores de leche por año; 5 a 10 provincias con más de 30 |
| **ENAHO** | Gasto en leche y lácteos (módulo 601: leche fresca 0403, evaporada 0401, queso 2401...); producción y venta de leche del hogar (módulo 2600, código 4116); Vaso de Leche y Qali Warma | Serie comparable desde 2007 | De 185 a 457 hogares productores de leche por año |
| **ENDES** | Hemoglobina y talla de niños de 6 a 59 meses; reses en el hogar (`HV246A`); consumo de leche fresca y queso del niño | 2010-2025 | Unos 1 500 niños con reses en el hogar sumando 2014-2025 |

Límites que mandan en el diseño:
- La ENA **no es panel de productores**: cada año son productores distintos.
- **No dice a quién se vende la leche** (acopiador, planta). Solo cantidad y precio por destino.
- En 2023 cambia el diseño de la ENA y la muestra de Puno se duplica. 2021 viene recortada.

## 4. Las propuestas

Ordenadas por prioridad. Las cinco usan R como lenguaje principal (paquetes `survey`, `fixest`,
`sae`, `sf` y la librería propia `faperu`). Python solo para extraer clima de Google Earth Engine.
Julia no hace falta: nada aquí es tan pesado como para necesitarla.

---

### Paper 1. El tiempo que tarda la genética en pagar (el que ya está avanzado)

**Título**: *The lag before genetic improvement pays: adoption timing and milk yield among Andean
smallholders, Peru 2014-2025.*
(En español: el retraso antes de que pague el mejoramiento genético.)

- **Problema**: el Estado promueve la inseminación artificial, pero nadie ha medido cuánto tarda en
  subir la leche. Si un programa se evalúa al año siguiente, parece un fracaso.
- **Objetivo**: estimar la curva entre años desde la adopción y rendimiento por vaca, y ver si la
  curva se aplana donde falta forraje o en altura.
- **Por qué es nuevo**: en la literatura mundial no se encontró ningún trabajo que mida ese retraso
  (la biología sugiere unos 30 meses hasta la primera lactancia de la hija). Todo lo que hay trata
  la adopción como sí o no.
- **Datos**: ENA, capítulos 400B y 500AB. Ya hay pipeline y primeros resultados: sin ventaja en los
  primeros dos años, ventaja desde el tercero.
- **Método**: puntaje de propensión generalizado para tratamiento continuo (años con la técnica),
  IPWRA, efectos fijos de distrito y año, todo con el diseño muestral.
- **Revista**: *Agricultural Systems* o *Journal of Agricultural Economics*.
- **Riesgo**: el competidor usa la misma encuesta. Ventaja nuestra: once rondas y los años desde la
  adopción, que ellos no usan.

---

### Paper 2. Heladas y leche en el altiplano

**Título**: *Frost and milk in the high Andes: yield losses, herd mortality and the switch from
selling milk to making cheese.*

- **Problema**: Puno sufre heladas todos los años y no hay ningún artículo revisado por pares que
  mida su efecto sobre la leche. Todo lo publicado afuera es sobre sequía y calor.
- **Objetivo**: medir cuánto cae el rendimiento y cuánto suben las muertes de vacunos tras un año
  de heladas fuertes, y si el productor responde pasando de vender leche a hacer queso.
- **Por qué es nuevo**: el frío de altura sobre la leche no está estudiado. Aragón, Oteiza y Rud
  (2021, *AEJ: Policy*) ya demostraron que una revista de primer nivel acepta datos del INEI
  unidos a clima en grilla.
- **Datos**: ENA (rendimiento, destino, muertes y su causa) + clima de Earth Engine: días de helada
  de ERA5-Land, lluvia de CHIRPS y pasto con NDVI de MODIS. El script de extracción ya está escrito
  en `src/gee/extraer_covariables.py`.
- **Método**: efectos fijos de distrito y año; la variación de las heladas entre años funciona
  como choque externo, así que aquí sí se puede hablar de efecto causal con más fuerza.
- **Revista**: *Climate Risk Management*, *World Development* o *European Review of Agricultural
  Economics*.
- **Encaja con el curso**: es estadística espacial pura, y usa Earth Engine.

---

### Paper 3. Vender la leche o hacer queso

**Título**: *Selling milk or making cheese? Market access and on-farm processing among Andean
dairy smallholders.*

- **Problema**: en Puno buena parte de la leche se convierte en queso en la misma finca. No se sabe
  si es una estrategia por falta de acopiador o una opción que paga más.
- **Objetivo**: explicar qué productor vende, cuál transforma y cuál consume, y comparar el ingreso
  por litro de cada camino.
- **Por qué es nuevo**: no se encontró ningún estudio cuantitativo con encuestas sobre el queso en
  finca. Lo que hay en Perú es un estudio de caso del valle del Mantaro (Fuentes Navarro et al., 2015).
- **Datos**: ENA, destinos de la leche con precio; ENAHO módulo 2600 como contraste en el hogar;
  distancia a ciudades con el mapa de accesibilidad de Earth Engine.
- **Método**: modelo de obstáculos múltiples (producir, vender, cuánto vender), al estilo de Burke
  et al. (2015), y logit multinomial fraccional para las proporciones de cada destino.
- **Revista**: *Agribusiness* o *Journal of Agricultural Economics*.

---

### Paper 4. Cuando la leche se vende y no se toma: vacas y nutrición infantil

**Título**: *Cows, milk markets and child anaemia in the Peruvian Andes.*

- **Problema**: tener vacas debería mejorar la nutrición del niño, pero si toda la leche se vende,
  puede que no. En África eso se demostró con talla (Hoddinott et al., 2015); en los Andes, nadie.
- **Objetivo**: ver si el efecto de tener reses sobre la hemoglobina y la talla depende de qué tan
  comercial es la leche en la provincia.
- **Por qué es nuevo**: **ningún trabajo peruano une ENA con ENDES**. Y la literatura mundial casi
  nunca mira anemia, que es el problema principal de Puno.
- **Ojo**: antes descartaste la anemia por saturada. Aquí la anemia no es el tema, sino el resultado
  de un mecanismo lechero que nadie ha medido. Es la propuesta de mayor impacto, pero también la más
  compleja (une tres encuestas).
- **Datos**: ENDES (niño), ENA (orientación comercial de la leche por provincia), ENAHO (consumo de
  lácteos).
- **Método**: regresión con interacción tenencia por orientación comercial, efectos fijos de
  provincia y año, diseño muestral.
- **Revista**: *Food Policy* o *Economics & Human Biology*.

---

### Paper 5. Mapa fino de la leche: estimación en áreas pequeñas

**Título**: *Small-area estimates of milk yield and the dairy yield gap for Peruvian districts.*

- **Problema**: la ENA no alcanza para dar cifras por distrito (mediana de 4 productores de leche por
  distrito). Los programas lecheros se reparten por distrito sin dato.
- **Objetivo**: producir rendimiento lechero y brecha por distrito con su error, combinando la
  encuesta con información auxiliar (censo 2017, altitud, NDVI).
- **Por qué es nuevo**: no se encontró ninguna estimación en áreas pequeñas de indicadores lecheros
  en ningún país, ni estimación en áreas pequeñas agropecuaria para el Perú.
- **Método**: modelo Fay-Herriot, también en su versión espacial (paquete `sae` de R).
- **Revista**: *Spatial Statistics* o *Agricultural Systems*.
- **Encaja con el curso**: es el más directamente de **Estadística Espacial**, y alimenta el visor de
  Earth Engine con mapas por distrito. Bueno para el trabajo final de curso.

---

### En reserva

- **Demanda de lácteos con ENAHO 2007-2025** (elasticidades por región con QUAIDS). Hueco de certeza
  media; es más de consumo que de producción.

## 5. Recomendación

1. **Terminar el Paper 1**, que ya tiene datos y resultados, para ganarle al grupo competidor.
2. **En paralelo, el Paper 5** como trabajo de Estadística Espacial: es el que más luce en el curso
   y reutiliza el visor.
3. **Después el Paper 2** (heladas), que comparte el clima de Earth Engine con el 5.
4. Los Papers 3 y 4 cuando los tres primeros estén encaminados.

Los cuartiles de revista se dan por conocimiento del SJR; hay que confirmarlos en scimagojr.com
antes de enviar.

## 6. Referencias clave (todas con DOI comprobado)

- Abebe, Alem (2025). Drought, livestock holding and milk production. *Eur. Rev. Agric. Econ.* 52(2):240-272. https://doi.org/10.1093/erae/jbaf014
- Aragón, Oteiza, Rud (2021). Climate change and agriculture: subsistence farmers' response to extreme heat. *AEJ: Economic Policy* 13(1):1-35. https://doi.org/10.1257/pol.20190316
- Burke, Myers, Jayne (2015). A triple-hurdle model of production and market participation in Kenya's dairy market. *AJAE* 97(4):1227-1246. https://doi.org/10.1093/ajae/aav009
- Fuentes Navarro et al. (2015). Differentiated markets... dairy processors and smallholders. *Agric. Syst.* 132:145-156. https://doi.org/10.1016/j.agsy.2014.10.003
- Headey, Hirvonen, Hoddinott (2018). Animal sourced foods and child stunting. *AJAE* 100(5):1302-1319. https://doi.org/10.1093/ajae/aay053
- Hoddinott, Headey, Dereje (2015). Cows, missing milk markets, and nutrition in rural Ethiopia. *J. Dev. Stud.* 51(8):958-975. https://doi.org/10.1080/00220388.2015.1018903
- Mayberry et al. (2017). Yield gap analyses to estimate attainable bovine milk yields. *Agric. Syst.* 155:43-51. https://doi.org/10.1016/j.agsy.2017.04.007
- Mendoza Zumaeta et al. (2026). Sustainability profiles of Peruvian dairy cattle producers using national survey data, 2021-2024. *Agriculture* 16(15):1648. https://doi.org/10.3390/agriculture16151648 (acceso abierto)
- Molina, Marhuenda (2015). sae: An R package for small area estimation. *R Journal* 7(1):81-98. https://doi.org/10.32614/RJ-2015-007
- Paredes Mamani, Escobar-Mamani (2018). El rol de la ganadería y la pobreza en el área rural de Puno. *Rev. Investig. Altoandinas* 20(1):39-60. https://doi.org/10.18271/ria.2018.329
- Stifel, Alderman (2006). The "Glass of Milk" subsidy program and malnutrition in Peru. *World Bank Econ. Rev.* 20(3):421-448. https://doi.org/10.1093/wber/lhl002
- Suri (2011). Selection and comparative advantage in technology adoption. *Econometrica* 79(1):159-209. https://doi.org/10.3982/ECTA7749
- Vilca Mamani et al. (2023). Impacto de los programas sociales alimentarios sobre la desnutrición infantil en la región de Puno. *Comuni@cción* 14(3):220-234. https://doi.org/10.33595/2226-1478.14.3.871
