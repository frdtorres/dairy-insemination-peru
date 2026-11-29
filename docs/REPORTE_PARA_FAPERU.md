# Lo que faperu debe corregir o absorber, visto desde la ENA

Fecha: 27 de noviembre de 2026, hora de Lima (UTC-5). Todo lo que sigue salió de construir la base
de leche con las 11 rondas de la ENA desde la caché local, no de leer la documentación. Las tablas
que lo respaldan son `results/tables/01_quiebres.csv` y `results/tables/02_cobertura_practicas.csv`.

## 1. El estrato muestral de la ENA no es `ESTRATO` antes de 2023

Es el hallazgo más importante para el paquete, y no se ve leyendo la documentación: hay que contar
los no respondidos.

- **2014-2019**: `ESTRATO` existe pero viene **vacío en el 98 % de las filas** (por ejemplo, 23 030
  de 23 549 en 2014; 23 895 de 24 927 en 2019). Tiene tres o cuatro niveles y no sirve como
  estrato. El que sí está completo es `DOMINIO`, con siete u ocho niveles.
- **2021-2022**: `ESTRATO` no existe en ningún módulo, tampoco en el capítulo 100. Solo `DOMINIO`.
- **2023-2025**: desaparece `DOMINIO` y aparece `ESTRATO` como un código de nueve dígitos con unos
  cuatro mil niveles, ahora sí completo.

Y las filas sin estrato tienen una explicación exacta: **son las empresas**. El cruce con `CODIGO`
da una tabla perfecta, sin una sola excepción en ninguna ronda revisada: todas las personas
naturales (`CODIGO` 1) tienen estrato y ninguna empresa (`CODIGO` 2) lo tiene. Son dos marcos
muestrales distintos y no deben entrar al mismo diseño.

Propuesta para faperu: que el diseño de la ENA se resuelva por ronda con una tabla de
equivalencias, y no con un nombre fijo de variable.

| Rondas | UPM | Estrato | Factor |
|---|---|---|---|
| 2014-2019 | `CONGLOMERADO` | `DOMINIO` (`ESTRATO` está vacío) | `FACTOR` |
| 2021-2022 | `CONGLOMERADO` | `DOMINIO` (no existe `ESTRATO`) | `FACTOR` |
| 2023-2025 | `NSEGM` | `ESTRATO` (no existe `DOMINIO`) | `FACTOR_PRODUCTOR` |

Dos cosas más que convendría que hiciera `fa_design()`:

1. Avisar con un mensaje con clase propia cuando cae en `DOMINIO`, para que quien estime no lo
   descubra en la revisión del paper.
2. Excluir o separar las empresas, en lugar de dejar que `svydesign()` falle con "missing values in
   strata" o, peor, que el analista rellene los vacíos con una categoría común y termine con un
   estrato único que se come toda la estratificación. Eso último fue lo que pasó en la primera
   versión de este trabajo y por eso vale la pena que el paquete lo impida.

## 2. El identificador del productor cambia de nombre dos veces

`NSELUA` hasta 2022 y `ID_PROD` desde 2023; `CONGLOMERADO` hasta 2022 y `NSEGM` desde 2023. La
clave que sí funciona en las 11 rondas es la combinación de ubigeo de seis dígitos, UPM, productor
y `UA`: con ella la unión entre el capítulo 400B y el 500AB sale al 100 % en todas las rondas
(`results/tables/03_union.csv`). Valdría la pena exponerla como `fa_key()` o como una columna
`id_ua` que faperu construya al leer.

## 3. La ENA no es un panel de productores

Entre 2024 y 2025 no hay ni una unidad agropecuaria en común con esa clave. Son cortes
transversales repetidos. Si el paquete llega a ofrecer una función de panel, debe dejarlo explícito
para la ENA y ofrecer solo agregación territorial.

## 4. El capítulo de prácticas pecuarias cambia tres veces

| Rondas | Prácticas (`P501A_*`) | Años de adopción (`P501AA_*`) | Mejoramiento genético |
|---|---|---|---|
| 2014-2019 | 22 | ninguna | una sola pregunta, `P501A_16` |
| 2021 | 6, solo de pastos | 6 | no se pregunta |
| 2022-2025 | 30 | 30 | tres técnicas: `16C` inseminación artificial, `16D` introducción de reproductores mejorados, `16E` transferencia de embriones |

La ronda 2021 es un cuestionario recortado, no un archivo incompleto. Cualquier serie de adopción
que la incluya sin avisar queda mal construida.

## 5. Las etiquetas de Stata vienen cortadas a 80 caracteres

En los `.dta` de 2022-2025 las etiquetas de `P501A_16C` a `P501A_16E` terminan en "mejoramiento
genético de i…" y no se puede distinguir inseminación artificial de introducción de reproductores
mejorados. El texto completo solo está en el PDF del diccionario
(`Diccionario_Datos_13_Cap500AB.pdf`). Si faperu va a ofrecer `fa_variables()` con etiquetas,
conviene que para la ENA tome las etiquetas del diccionario y no del `.dta`, o que al menos
documente el truncamiento.

## 6. Errores de captura que el paquete no debe arreglar, pero sí poder detectar

- La ENA 2017 trae un puñado de registros donde la cantidad destinada a venta es mil veces mayor
  que la producción declarada: la media de la razón venta sobre producción sube a 0,74 cuando la
  mediana es 0 y solo el 0,07 % de los casos pasa de 1. Es un error de digitación de unidades.
- La ronda 2019 se sale de la serie: el primer cuartil de producción es de 960 litros frente a 360
  en 2018 y 400 en 2021, con el mismo número de vacas declaradas y la misma etiqueta de pregunta.
  Antes de usar esa ronda en una tendencia hay que confirmar el periodo de referencia en su ficha
  técnica. No es algo que el paquete pueda arreglar, pero sí algo que debería estar anotado.
- El rendimiento por vaca tiene colas imposibles (hasta millones de litros por vaca) por la misma
  razón. En este trabajo se recorta al 1 y 99.

No le toca al paquete corregir el dato, pero `fa_quality()` podría marcar como sospechosa una
razón de destino sobre producción mayor que uno.

## 7. Formato por ronda

El capítulo 400B viene en SPSS en 2014-2016, en Stata de 2017 en adelante, y el nombre del archivo
cambia de caja y de número de prefijo (`08_Cap400B.SAV`, `10_Cap400b.sav`, `11_CAP400B.dta`). La
búsqueda por patrón insensible a la caja funciona; la ruta fija no. Ya está así en faperu, pero
conviene una prueba de regresión con estos once nombres reales.
