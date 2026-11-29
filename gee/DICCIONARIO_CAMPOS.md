# Campos del shapefile que se sube a Earth Engine

El shapefile corta los nombres de campo a 10 caracteres, por eso van cortos. La app los vuelve a
traducir a texto legible.

## Identificación

| Campo | Qué es |
|---|---|
| `cod` | ubigeo de 2 dígitos (departamento) o 4 (provincia) |
| `dep` | código de departamento, para el filtro |
| `nombre` | nombre del territorio |

## Sufijo de año

`0` todas las rondas juntas, `1` 2021, `2` 2022, `3` 2023, `4` 2024, `5` 2025.

## Por año

| Campo | Qué es |
|---|---|
| `n<año>` | productores encuestados (muestra sin ponderar) |
| `pr<año>` | productores de leche estimados (expandido) |
| `lt<año>` | litros al año estimados (expandido) |

## Indicadores

Valor en `<letra><año>`, error estándar en `e<letra><año>`.

| Letra | Indicador | Unidad |
|---|---|---|
| `r` | rendimiento lechero | litros por vaca y año |
| `k` | vacas en producción | cabezas por productor |
| `c` | precio de venta | soles por litro |
| `i` | inseminación artificial | proporción |
| `p` | introducción de reproductores mejorados | proporción |
| `g` | alguna técnica de mejoramiento genético | proporción |
| `o` | buenas prácticas de ordeño | proporción |
| `f` | almacenamiento de forraje | proporción |
| `b` | uso de alimento balanceado | proporción |
| `s` | registros de producción y reproducción | proporción |
| `t` | rotación de canchas de pastoreo | proporción |
| `v` | leche destinada a la venta | proporción de la producción |
| `d` | leche destinada a derivados | proporción de la producción |

Ejemplo: `r5` es el rendimiento en 2025 y `er5` su error estándar; `i0` es la adopción de
inseminación artificial con todas las rondas juntas.
